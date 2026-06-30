# Semantic Indexing — Feature Technical Design

## Purpose

This document describes the architectural realization of the Semantic Indexing feature.

Semantic Indexing converts Vault text descriptions into vector embeddings using external AI providers, forming the basis for intelligent Team Suggestion. This is one of the few stages where compilation interacts with an external service.

---

## Feature Specification

* **Feature:** docs/raw/feature/semantic-indexing.md
* **Architecture:** docs/raw/architecture/compilation-pipeline.md

---

## Participating Components

### Index Generator
Extracts text from Personas and Skills, batches them, and orchestrates calls to the AI Provider Abstraction.

### AI Provider Abstraction
An interface abstracting the external LLM/Embedding service (e.g., OpenAI, Ollama). Ensures the compiler isn't tightly coupled to a single vendor.

### Semantic Index (Memory Model)
A local vector store mapping entity IDs to their dense vector representations for rapid similarity search.

---

## Component Interactions

```text
Extracted Text (Personas, Skills)
      │
      ▼
Index Generator ───▶ AI Provider Abstraction (Fetch Embeddings)
      │
      ▼
Semantic Index (In-Memory Vector Store)
```

---

## Runtime Constraints
* Must gracefully handle rate limits and retries from the external AI Provider.
* Must hash inputs to avoid re-generating embeddings for text that hasn't changed (caching).

## External Dependencies
* The AI Provider (external) is critical. If unreachable, the compilation pipeline cannot produce the Semantic Index.

## Failure Handling
* Network failures or provider errors will pause the index generation. After a configured retry threshold, compilation will fail.
