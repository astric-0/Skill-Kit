# Skill-Kit

A portable collection of AI skills, tools, scripts, and automation workflows. Version-controlled and designed to be easily deployed to any new development setup.

## Structure

```
Skill-Kit/
├── README.md              # This file
├── AGENTS.md              # AI-readable index of all skills and tools
├── skills/                # One folder per skill
│   └── <skill-name>/
│       ├── SKILL.md       # Standard skill definition (YAML frontmatter + instructions)
│       ├── scripts/       # Skill-specific scripts
│       ├── resources/     # Templates, configs, etc.
│       └── examples/      # Usage examples
├── shared/                # Resources shared across multiple skills
│   ├── scripts/           # Shared PowerShell/shell scripts
│   ├── tools/             # Shared utilities and tools
│   └── functions/         # Common PowerShell functions/modules
└── setup/
    ├── install.ps1        # Deploys skills to ~/.gemini or target location
    └── manifest.json      # Lists all skills + metadata for automation
```

## How It Works

1. Skills are created during development conversations following the standard Antigravity skill structure.
2. After a skill is validated, it gets copied here for safekeeping and portability.
3. On a new machine, run `setup/install.ps1` to deploy all skills.

## Related

- **Notes & Tracking**: `C:\Notes\Projects\Skill-Kit\`
- **Issue naming**: `001-title.md` format
