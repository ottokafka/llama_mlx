import Vapor
import MLX
import MLXLLM
import MLXLMCommon
import MLXHuggingFace
import HuggingFace
import Tokenizers
import Foundation

public actor ModelManager {
    public static let shared = ModelManager()
    
    public var container: ModelContainer?
    
    private init() {}
    
    /// Loads the model synchronously blocking operations until ready.
    public func load(modelId: String) async throws {
        let config = ModelConfiguration(id: modelId)
        self.container = try await #huggingFaceLoadModelContainer(configuration: config)
    }
    
    public func generate(
        messages: [[String: String]],
        temperature: Float = 0.7,
        maxTokens: Int = 1000,
        enableThinking: Bool = false,
        streamChunkHandler: ((String) -> Void)? = nil
    ) async throws -> String {
        guard let container = self.container else {
            throw Abort(.internalServerError, reason: "MLX Model not loaded into container.")
        }
        
        let parameters = GenerateParameters(
            maxTokens: maxTokens,
            temperature: temperature
        )
        
        return try await container.perform { context in
            
            let tokens = try context.tokenizer.applyChatTemplate(
                messages: messages,
                tools: nil,
                additionalContext: ["enable_thinking": enableThinking]
            )
            let promptString = context.tokenizer.decode(tokenIds: tokens)
            print("PROMPT STRING SENT TO MODEL:\n\(promptString)\n[END PROMPT]")
            fflush(stdout)
            
            let input = try await context.processor.prepare(input: UserInput(
                messages: messages,
                additionalContext: ["enable_thinking": enableThinking]
            ))
            
            let stream = try MLXLMCommon.generate(
                input: input,
                parameters: parameters,
                context: context
            )
            
            var fullText = ""
            
            for try await generation in stream {
                // FIX: Exhaustive switch handling .toolCall and future-proofing
                switch generation {
                case .chunk(let text):
                    streamChunkHandler?(text)
                    fullText += text
                    
                case .toolCall(_):
                    // If you want to support OpenAI tool calling later, it would map here.
                    // For now, we safely ignore it.
                    break
                    
                case .info(_):
                    // Final generation metrics
                    break
                    
                @unknown default:
                    // Future-proofs against MLX adding more cases in upcoming versions
                    break
                }
            }
            
            return fullText
        }
    }
}