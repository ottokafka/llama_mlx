// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MLXOpenAIServer",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        // Vapor for the API server
        .package(url: "https://github.com/vapor/vapor.git", from: "4.89.0"),
        // MLX Swift LM (v3.x)
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", .upToNextMajor(from: "3.0.0")),
        .package(url: "https://github.com/huggingface/swift-huggingface", from: "0.9.0"),
        .package(url: "https://github.com/huggingface/swift-transformers", from: "1.3.0"),
    ],
    targets: [
        .executableTarget(
            name: "Server",
            dependencies: [
                .product(name: "Vapor", package: "vapor"),
                .product(name: "MLXLLM", package: "mlx-swift-lm"),
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
                .product(name: "MLXHuggingFace", package: "mlx-swift-lm"),
                .product(name: "HuggingFace", package: "swift-huggingface"),
                .product(name: "Tokenizers", package: "swift-transformers"),
            ]
        )
    ]
)