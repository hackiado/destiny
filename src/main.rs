use axum::extract::ws::{Message, WebSocket};
use axum::http::StatusCode;
use axum::{
    extract::{Query, State, WebSocketUpgrade},
    response::IntoResponse,
    routing::get,
    Json, Router,
};
use diesel::prelude::*;
use diesel::QueryDsl;
use diesel_async::pooled_connection::AsyncDieselConnectionManager;
use diesel_async::RunQueryDsl;
use diesel_async::{pooled_connection::bb8::Pool, AsyncPgConnection};
use serde::{Deserialize, Serialize};
use std::{net::SocketAddr, sync::Arc};
use tokio::try_join;
use tracing::info;
use tracing_subscriber::{fmt, EnvFilter};

mod schema;
mod models {
    use chrono::{DateTime, Utc};
    use super::*;

    #[derive(Queryable, Serialize)]
    pub struct Cube {
        pub id: i64,
        pub workspace_id: i64,
        pub name: String,
        pub slots: i32,
        pub active_slot: i32,
        #[serde(with = "chrono::serde::ts_seconds")]
        pub created_at: DateTime<Utc>,
        #[serde(with = "chrono::serde::ts_seconds")]
        pub updated_at: DateTime<Utc>,
    }
}

#[derive(Debug, Deserialize)]
struct AppConfig {
    general: General,
    database: Database,
}
#[derive(Debug, Deserialize)]
struct General {
    name: String,
    http_port: u16,
    ws_port: u16,
}
#[derive(Debug, Deserialize)]
struct Database {
    url: String,
    pool_max: usize,
}

#[derive(Clone)]
struct AppState {
    cfg: Arc<AppConfig>,
    pool: Pool<AsyncPgConnection>,
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    // logs
    fmt()
        .with_env_filter(EnvFilter::from_default_env().add_directive("info".parse()?))
        .init();

    // config
    let cfg = load_config()?;
    info!("Starting {}…", cfg.general.name);

    // pool
    let manager = AsyncDieselConnectionManager::<AsyncPgConnection>::new(cfg.database.url.clone());
    let pool = Pool::builder()
        .max_size(cfg.database.pool_max as u32)
        .build(manager)
        .await?;

    let state = AppState {
        cfg: Arc::new(cfg),
        pool,
    };

    // HTTP API
    let app = Router::new()
        .route("/health", get(health))
        .route("/v1/cubes", get(list_cubes)) // ← pas de virgule manquante, on enchaîne
        .with_state(state.clone());

    // WS (option: servir sur le même port si tu préfères)
    let ws_app = Router::new()
        .route("/ws", get(ws_handler))
        .with_state(state.clone());

    // listeners
    let http_addr: SocketAddr = format!("0.0.0.0:{}", state.cfg.general.http_port).parse()?;
    let ws_addr: SocketAddr = format!("0.0.0.0:{}", state.cfg.general.ws_port).parse()?;

    let http = axum::serve(
        tokio::net::TcpListener::bind(http_addr).await?,
        app.into_make_service(),
    );
    let ws = axum::serve(
        tokio::net::TcpListener::bind(ws_addr).await?,
        ws_app.into_make_service(),
    );

    info!("HTTP  listening on https://{}", http_addr);
    info!("WS    listening on ws://{}", ws_addr);

    try_join!(http, ws)?;
    Ok(())
}

fn load_config() -> anyhow::Result<AppConfig> {
    let c = config::Config::builder()
        .add_source(config::File::with_name("destiny").required(true))
        .add_source(config::Environment::with_prefix("DESTINY").separator("__"))
        .build()?;
    Ok(c.try_deserialize()?)
}

async fn health(State(st): State<AppState>) -> impl IntoResponse {
    Json(serde_json::json!({
        "status":"ok",
        "name": st.cfg.general.name,
    }))
}

#[derive(Deserialize)]
struct ListCubesParams {
    workspace_id: i64,
}

async fn list_cubes(
    State(st): State<AppState>,
    Query(q): Query<ListCubesParams>,
) -> Result<Json<Vec<models::Cube>>, axum::http::StatusCode> {
    use crate::schema::cubes::dsl::*;
    let mut conn = st
        .pool
        .get()
        .await
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let rows = cubes
        .filter(workspace_id.eq(q.workspace_id))
        .load::<models::Cube>(&mut conn)
        .await
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    Ok(Json(rows))
}

async fn ws_handler(ws: WebSocketUpgrade, State(st): State<AppState>) -> impl IntoResponse {
    ws.on_upgrade(move |socket| handle_socket(socket, st))
}

async fn handle_socket(mut socket: WebSocket, _st: AppState) {
    info!("WS client connected");
    while let Some(Ok(msg)) = socket.recv().await {
        match msg {
            Message::Text(t) => {
                info!("WS recv: {t}");
                let _ = socket.send(Message::Text("{\"ok\":true}".into())).await;
            }
            Message::Binary(_) => {}
            Message::Ping(p) => {
                let _ = socket.send(Message::Pong(p)).await;
            }
            Message::Close(_) => break,
            _ => {}
        }
    }
    info!("WS client disconnected");
}
