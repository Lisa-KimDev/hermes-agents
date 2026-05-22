# Tools and Skills Inventory

## Agent Tool Access

Each agent has a specific set of tools available. Tool access determines what operations an agent can perform.

### Lisa — Full Tool Access

Lisa has access to all available tools:

| Tool | Category | Description |
|------|----------|-------------|
| `terminal` | System | Execute shell commands |
| `file` | System | Read, write, and manage files |
| `browser` | Web | Web browsing and page interaction |
| `web` | Web | HTTP requests and API calls |
| `code_execution` | Compute | Run code in sandboxed environments |
| `delegation` | Agent | Delegate tasks to other agents |
| `cron` | Scheduling | Schedule recurring tasks |
| `memory` | Storage | Persistent key-value memory |
| `skills` | Extension | Load and execute skill scripts |
| `tts` | Output | Text-to-speech synthesis |
| `vision` | Input | Image analysis and description |

### Spock — Limited Tool Access

Spock has access to development-oriented tools:

| Tool | Category | Description |
|------|----------|-------------|
| `terminal` | System | Execute shell commands |
| `file` | System | Read, write, and manage files |
| `browser` | Web | Web browsing and page interaction |

### Isaac — No Tool Access

Isaac has **no tool access**. It operates as a conversational agent only, processing and responding to messages without the ability to interact with external systems.

---

## Skills System

Skills extend agent capabilities through loadable scripts, templates, and reference documents. Skills are defined by a `SKILL.md` file with YAML frontmatter.

### SKILL.md Format

```markdown
---
name: skill-name
description: Brief description of the skill
category: category-name
version: 1.0.0
---

# Skill Name

Detailed instructions for using this skill...
```

#### YAML Frontmatter Fields

- **`name`**: Unique identifier for the skill (required)
- **`description`**: Human-readable summary (required)
- **`category`**: Grouping category (required)
- **`version`**: Semantic version (optional)

### Categories

Skills are organized into the following categories:

- **`communication`** — Email, messaging, and notification skills
- **`development`** — Code generation, testing, and deployment
- **`integration`** — Third-party service integrations
- **`media`** — Image, audio, and video processing
- **`productivity`** — Task management and automation
- **`reference`** — Documentation and knowledge base

### Skill Types

Skills can contain:

- **Scripts**: Executable Python or shell scripts that perform actions
- **Templates**: Reusable templates for generating content
- **References**: Documentation and knowledge for the agent to consult

---

## Notable Skills

### `google-workspace`

- **Category**: integration
- **Agent**: Lisa
- **Description**: Full Google Workspace integration (Gmail, Calendar, Drive, Docs, Sheets, Contacts) via OAuth2.
- **Details**: See [google-workspace.md](google-workspace.md)

### `himalaya`

- **Category**: communication
- **Agent**: Spock
- **Description**: Terminal-based email access via Himalaya CLI with IMAP/SMTP.
- **Details**: See [email.md](email.md)

### `image-generation`

- **Category**: media
- **Agent**: Lisa
- **Description**: AI image generation using the Pollinations API. Integrated with the Lisa Omnipresent PWA.
- **Details**: Generates images from text prompts with configurable styles and dimensions.

### `architecture-diagram`

- **Category**: development
- **Agent**: Lisa
- **Description**: Generate architecture diagrams from text descriptions. Produces visual representations of system architectures.

### `claude-design`

- **Category**: development
- **Agent**: Lisa
- **Description**: Interface with Claude for design review and feedback. Enables cross-model collaboration for UI/UX design tasks.

---

## Additional Agent Capabilities

### Foundry (Spock Only)

Spock has access to **Foundry**, an Ethereum development framework:

- Smart contract compilation and deployment
- Solidity testing with Forge
- Cast for blockchain interactions
- Local testnet (Anvil) for development

### ethers.js v6 (Spock Only)

Spock has **ethers.js v6** available for JavaScript-based blockchain interactions:

- Contract interaction and event listening
- Wallet management and transaction signing
- Provider connections to Ethereum networks
- ABI encoding/decoding

### GitHub CLI (Spock Only)

Spock has the **GitHub CLI** (`gh`) installed and configured:

```bash
# Create pull requests
gh pr create --title "Title" --body "Description"

# List issues
gh issue list

# Create repositories
gh repo create

# Manage workflows
gh workflow run <workflow_name>
```

This enables Spock to manage code repositories, issues, and pull requests directly from the terminal.
