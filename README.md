# llama_mlx

```sh
swift build -c release
.build/release/MLXOpenAIServer --model sleepy186247/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-mlx-8Bit
```

An OpenAI-compatible API server written in Swift, powered by `swift-nio` and `mlx-swift-lm` for running Local LLMs efficiently on Apple Silicon.

## Architecture

The project is structured into three main targets:
- **`LlamaMlxServer`**: A reusable Swift library containing the core HTTP NIO handler, OpenAI API request/response structures, and model loading logic.
- **`llama_mlx`**: The executable command line entrypoint that runs the server.
- **`LlamaMlxServerTests`**: Integration tests utilizing `XCTest` to verify API conformance (using a mock echo completion handler to avoid downloading models during tests).

```
Sources/
├── LlamaMlxServer/
│   ├── Server.swift          # NIO HTTP server bootstrap, routing, and types
│   └── OpenaiServer.swift    # MLX model loader and completion implementation
└── llama_mlx/
    └── main.swift            # CLI execution and config
Tests/
└── LlamaMlxServerTests/
    └── ServerTests.swift     # XCTest integration tests for all endpoints
```

## Setup & Installation

Ensure you have Swift 6.0+ installed (e.g. from Xcode or [swift.org](https://swift.org)).

Clone the repository and build the project:

```bash
swift build -c release
```

### Metal Shaders Compilation (Important)

Because command-line `swift build` (Swift Package Manager) does not automatically compile or bundle `.metal` shader files into build directories, MLX will fail at runtime with the error `Failed to load default metallib` when attempting to load weights onto the GPU.

To fix this, we have provided a script `compile_metal.sh` which compiles the shaders and copies the generated `mlx.metallib` into the appropriate build target directories:

```bash
# Compile and install the Metal shader library:
./compile_metal.sh
```

Ensure you run `./compile_metal.sh` after running `swift build` so that the executable can locate the Metal library next to the binary.

## Running Tests

To run the automated API suite to verify the server endpoints:

```bash
swift test
```

## Running the Server

Start the OpenAI-compatible server using the built executable:

```bash
swift run llama_mlx [options]
```

### Options

- `--model <name>`: The HuggingFace MLX model ID (default: `"sleepy186247/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-mlx-8Bit"`).
- `--host <ip>`: The host interface to bind the server to (default: `127.0.0.1`).
- `--port <number>`: The port to listen on (default: `8080`).

Example:
```bash
swift run llama_mlx --model sleepy186247/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-mlx-8Bit --port 8080
```

---

## API Examples

You can test the server endpoints using `curl` or any OpenAI client (e.g. OpenAI SDK, LibreChat, etc.).

### 1. Health Check
```bash
curl http://127.0.0.1:8080/health
```
**Response:**
```json
{"status":"ok"}
```

### 2. List Models
```bash
curl http://127.0.0.1:8080/v1/models
```
**Response:**
```json
{
  "object": "list",
  "data": [
    {
      "id": "local-mlx",
      "object": "model",
      "created": 1700000000,
      "owned_by": "local"
    }
  ]
}
```

### 3. Chat Completion (Non-Streaming)
```bash
curl -X POST http://127.0.0.1:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "local-mlx",
    "messages": [
      {"role": "user", "content": "Tell me a joke."}
    ],
    "stream": false
  }'
```

### 4. Chat Completion (Streaming SSE)
```bash
curl -X POST http://127.0.0.1:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "local-mlx",
    "messages": [
      {"role": "user", "content": "Explain relativity in one sentence."}
    ],
    "stream": true
  }'
```

### 5. Legacy Completion
```bash
curl -X POST http://127.0.0.1:8080/v1/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "local-mlx",
    "prompt": "The capital of France is"
  }'
```
