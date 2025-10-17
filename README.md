# AI Music Genre Classifier

A blockchain-based system built on Stacks that uses AI to analyze and classify music into genres and subgenres with high accuracy.

## Overview

This project implements a decentralized AI music genre classification system that goes beyond simple categorization to identify musical influences, mood, tempo, and instrumentation. The system can be integrated with music libraries to organize collections, streaming services to improve recommendations, and research platforms to analyze musical trends.

## Key Features

- **Advanced Audio Analysis**: Extracts spectral features, rhythmic patterns, harmonic content, and timbral characteristics from audio
- **Deep Learning Classification**: Uses neural network models trained on millions of songs to identify genres and subgenres
- **Cross-Genre Detection**: Identifies multiple influences and provides confidence scores for genre tags
- **Decentralized Architecture**: Built on Stacks blockchain to ensure transparency and immutability of classification results

## Smart Contracts

The system is powered by two main Clarity smart contracts:

1. **audio-feature-extraction**: Processes audio data to extract essential musical features, including:
   - Spectral analysis (mel-frequency cepstral coefficients)
   - Rhythmic pattern detection
   - Harmonic content analysis
   - Instrument and vocal characteristic identification

2. **genre-classification-model**: Applies machine learning algorithms to classify music, including:
   - Primary genre classification
   - Subgenre identification
   - Cross-genre influence detection
   - Confidence scoring for classification results

## Technical Architecture

The system operates through these key components:

1. **Data Processing**: Audio files are processed to extract standardized feature vectors
2. **Feature Storage**: Musical features are stored on-chain with secure references
3. **Classification Engine**: Deep learning models analyze features to determine genre associations
4. **Results Management**: Classification results are stored with confidence metrics and accessible via API

## Use Cases

- **Music Libraries**: Automated organization of music collections
- **Streaming Platforms**: Enhanced recommendation engines based on detailed genre analysis
- **Music Research**: Data for analyzing trends and evolution of musical genres
- **Content Creation**: Helps creators properly tag and categorize their music

## Development

This project is built using Clarity smart contract language on the Stacks blockchain. See the contracts directory for implementation details.

## License

This project is open source and available under the MIT license.