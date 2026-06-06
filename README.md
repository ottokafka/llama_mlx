# llama_mlx

Installation 

```sh
swift build
./compile_metal.sh
swift run
```

### Metal Shaders Compilation (Important)

Because command-line `swift build` (Swift Package Manager) does not automatically compile or bundle `.metal` shader files into build directories, MLX will fail at runtime with the error `Failed to load default metallib` when attempting to load weights onto the GPU.

To fix this, we have provided a script `compile_metal.sh` which compiles the shaders and copies the generated `mlx.metallib` into the appropriate build target directories:

```bash
# Compile and install the Metal shader library:
./compile_metal.sh
```

Ensure you run `./compile_metal.sh` after running `swift build` so that the executable can locate the Metal library next to the binary.

# Run the server

```sh
swift run
```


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
