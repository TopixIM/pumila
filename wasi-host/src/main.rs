use std::env;
use std::net::SocketAddr;
use std::path::PathBuf;

use pumila_wasi_host::start_server;

#[tokio::main]
async fn main() {
    let port: u16 = env::var("PORT")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(11011);
    let component_path = env::var("PUMILA_COMPONENT")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from(".calcit/wasi-out/pumila-realtime.component.wasm"));
    let storage_path = env::var("PUMILA_STORAGE")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("storage.cirru"));

    let addr: SocketAddr = ([127, 0, 0, 1], port).into();
    let handle = start_server(addr, &component_path, Some(storage_path.clone()))
        .await
        .unwrap_or_else(|err| {
            eprintln!("Failed to start pumila-wasi-host: {err}");
            std::process::exit(1);
        });

    println!(
        "Pumila WASI host listening on {} (health: {}, storage: {})",
        handle.ws_url(),
        handle.health_url(),
        storage_path.display()
    );

    if tokio::signal::ctrl_c().await.is_ok() {
        println!("Shutting down pumila-wasi-host...");
    }
    handle.shutdown().await;
}
