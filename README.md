# CSS-Zen-Gardener

> Prunes specificity jungles into tranquil styles.

## Overview

CSS-Zen-Gardener is a blockchain-based smart contract system designed to manage and optimize CSS styling workflows. This project brings the principles of the CSS Zen Garden to the blockchain, providing decentralized tools for managing CSS specificity, tracking unused selectors, and visualizing cascade rules.

## Architecture

The system consists of two core smart contracts:

### 1. Dead-Class-Composter
**Purpose:** Turns unused selectors into mulch

This contract identifies, tracks, and manages unused CSS classes and selectors within a project. It provides a decentralized registry for marking selectors as unused, allowing developers to maintain clean stylesheets across distributed teams.

**Key Features:**
- Register and track CSS selectors
- Mark selectors as unused/dead
- Maintain historical records of selector usage
- Enable cleanup recommendations
- Support for batch operations

### 2. Cascade-Visualizer
**Purpose:** Shows who wins the style battle and why

This contract provides visualization and tracking of CSS cascade rules, helping developers understand style precedence and specificity conflicts in a transparent, immutable way.

**Key Features:**
- Track style rule applications
- Calculate and store specificity scores
- Visualize cascade hierarchies
- Record style rule conflicts
- Provide precedence analysis

## Smart Contract Features

### Data Structures
- Selector registries with ownership tracking
- Specificity score calculations
- Historical usage metrics
- Conflict resolution logs
- Cleanup recommendations

### Security
- Principal-based access control
- Immutable audit trails
- Safe state transitions
- Error handling and validation

### Use Cases
1. **Team Collaboration:** Share CSS cleanup decisions across distributed teams
2. **Style Auditing:** Maintain transparent records of style changes
3. **Technical Debt:** Track and prioritize CSS refactoring needs
4. **Education:** Learn cascade rules through recorded examples
5. **Automation:** Integrate with CI/CD for style hygiene checks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd CSS-Zen-Gardener

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Run in console mode
clarinet console
```

## Project Structure

```
CSS-Zen-Gardener/
├── contracts/
│   ├── dead-class-composter.clar
│   └── cascade-visualizer.clar
├── tests/
│   ├── dead-class-composter.test.ts
│   └── cascade-visualizer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Development Workflow

1. **Contract Development:** Write Clarity contracts in the `contracts/` directory
2. **Testing:** Create corresponding tests in the `tests/` directory
3. **Validation:** Run `clarinet check` to validate syntax
4. **Deployment:** Configure deployment settings in `settings/` files

## Contract Interactions

### Dead-Class-Composter
```clarity
;; Register a new selector
(register-selector "button-primary" u100)

;; Mark as unused
(mark-as-dead "button-primary")

;; Get selector status
(get-selector-info "button-primary")
```

### Cascade-Visualizer
```clarity
;; Record a style rule
(add-style-rule "h1" u1000 "color: blue")

;; Calculate specificity
(calculate-specificity u0 u1 u0)

;; Get winning rule
(get-cascade-winner "h1")
```

## Contributing

This project follows best practices for Clarity smart contract development:
- Clean, readable code
- Comprehensive error handling
- Thorough testing
- Clear documentation

## Technology Stack

- **Language:** Clarity
- **Framework:** Clarinet
- **Testing:** Vitest + Clarinet SDK
- **Blockchain:** Stacks

## Roadmap

- [x] Core contract implementation
- [ ] Comprehensive test suite
- [ ] Frontend integration
- [ ] CLI tools for automation
- [ ] Advanced analytics features

## License

MIT License - see LICENSE file for details

## Resources

- [Clarity Documentation](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [CSS Zen Garden](http://www.csszengarden.com/)
- [Stacks Blockchain](https://www.stacks.co/)

## Support

For questions and support, please open an issue in the GitHub repository.

---

**Built with clarity, deployed with confidence.**
