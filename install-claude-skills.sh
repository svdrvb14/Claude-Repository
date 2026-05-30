#!/usr/bin/env bash
# install-claude-skills.sh
#
# Installs 10 GitHub Claude-skill repos as global skills under ~/.claude/skills/
# and registers a local plugin marketplace under ~/.claude/plugins/marketplaces/local/.
#
# Idempotent: re-running will overwrite existing copies.
#
# Usage:
#   bash install-claude-skills.sh
#
# Requires: git, bash 4+

set -euo pipefail

SKILLS_DIR="${HOME}/.claude/skills"
PLUGINS_DIR="${HOME}/.claude/plugins/marketplaces/local"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$SKILLS_DIR" "$PLUGINS_DIR/.claude-plugin"

echo "==> Cloning 10 skill repositories into $TMP_DIR"
cd "$TMP_DIR"

REPOS=(
  "https://github.com/nextlevelbuilder/ui-ux-pro-max-skill.git"
  "https://github.com/blader/humanizer.git"
  "https://github.com/AgriciDaniel/claude-seo.git"
  "https://github.com/coreyhaines31/marketingskills.git"
  "https://github.com/agamm/claude-code-owasp.git"
  "https://github.com/nizos/tdd-guard.git"
  "https://github.com/NeoLabHQ/context-engineering-kit.git"
  "https://github.com/K-Dense-AI/claude-scientific-skills.git"
  "https://github.com/thedotmack/claude-mem.git"
)
for url in "${REPOS[@]}"; do
  git clone --depth=1 "$url" >/dev/null 2>&1 && echo "  cloned $(basename "$url" .git)"
done

# Sparse-clone anthropics/claude-code for the frontend-design plugin only.
git clone --depth=1 --filter=blob:none --sparse https://github.com/anthropics/claude-code.git >/dev/null 2>&1
( cd claude-code && git sparse-checkout set plugins/frontend-design >/dev/null )
echo "  cloned anthropics/claude-code (sparse: plugins/frontend-design)"

echo "==> Copying repos into $SKILLS_DIR"
for d in humanizer claude-code-owasp claude-seo marketingskills tdd-guard \
         context-engineering-kit claude-scientific-skills claude-mem ui-ux-pro-max-skill; do
  rm -rf "$SKILLS_DIR/$d"
  cp -r "$d" "$SKILLS_DIR/$d"
  rm -rf "$SKILLS_DIR/$d/.git"
  # Strip large demo GIFs to save disk
  find "$SKILLS_DIR/$d" -name "*.gif" -size +1M -delete 2>/dev/null || true
  echo "  copied $d"
done
rm -rf "$SKILLS_DIR/frontend-design"
cp -r claude-code/plugins/frontend-design "$SKILLS_DIR/frontend-design"
rm -rf "$SKILLS_DIR/frontend-design/.git"
# Promote the inner SKILL.md to the root so Claude Code discovers it
cp "$SKILLS_DIR/frontend-design/skills/frontend-design/SKILL.md" "$SKILLS_DIR/frontend-design/SKILL.md"
echo "  copied frontend-design"

echo "==> Writing top-level SKILL.md for repos that need one"

write_skill() {
  local path="$1"
  local body="$2"
  cat > "$path" <<EOF
$body
EOF
}

write_skill "$SKILLS_DIR/claude-code-owasp/SKILL.md" '---
name: claude-code-owasp
description: Security review and secure coding guidance based on OWASP Top 10:2025, ASVS 5.0, LLM Top 10 (2025), and Agentic AI security (2026). Use when reviewing code for security vulnerabilities, implementing authentication/authorization, handling user input, working with LLMs/agents, or discussing web application security. Bundles the full owasp-security skill plus the OWASP 2025-2026 reference report.
---

# claude-code-owasp

Comprehensive OWASP-based security skill. For detailed guidance read `.claude/skills/owasp-security/SKILL.md` and `OWASP-2025-2026-Report.md`.'

write_skill "$SKILLS_DIR/claude-mem/SKILL.md" '---
name: claude-mem
description: Memory compression system for Claude Code — persist context across sessions via knowledge-graph compression. Use when the user wants to enable cross-session memory, install or configure claude-mem, work with MCP memory plugins, or compress/restore conversation transcripts. Includes the openclaw runtime, plugin manifest, install scripts, and full SKILL.md docs.
---

# claude-mem

Memory compression and cross-session persistence. Runtime details in `openclaw/SKILL.md`.'

write_skill "$SKILLS_DIR/claude-scientific-skills/SKILL.md" '---
name: claude-scientific-skills
description: Library of 90+ scientific computing and bioinformatics skills — anndata, biopython, pydicom, pyopenms, matplotlib, networkx, scvi-tools, pymc, qiskit, cirq, astropy, dask, transformers, nextflow, cellxgene-census, hypothesis-generation, scientific-writing, peer-review, citation-management, and many more. Use when the user works on scientific computing, bioinformatics, cheminformatics, neuroscience, genomics, imaging, quantum computing, or scientific writing tasks. Each domain has its own SKILL.md under skills/.
---

# claude-scientific-skills

K-Dense-AI scientific skill library. Browse `skills/` for individual domains and load the matching `skills/<name>/SKILL.md`.'

write_skill "$SKILLS_DIR/claude-seo/SKILL.md" '---
name: claude-seo
description: Comprehensive SEO analysis and optimization toolkit — 25 sub-skills covering technical SEO, content quality (E-E-A-T, QRG), Schema.org generators, Core Web Vitals (CrUX/PageSpeed), hreflang, image SEO, local/GEO SEO, AI search & citation optimization, backlinks, semantic clustering, SXO, ecommerce SEO, programmatic SEO, drift monitoring, and SSRF-safe headless rendering. Use when the user wants SEO audits, content briefs, schema generation, page/site analysis, AI-search optimization, or any technical-SEO task. Pairs with optional MCP extensions (DataForSEO, Firecrawl, Ahrefs, Bing Webmaster, SE Ranking, Profound).
---

# claude-seo

Full SEO toolkit bundled as a skill. 25 sub-skills in `skills/`, 18 sub-agents in `agents/`, 7 MCP extensions in `extensions/`.'

write_skill "$SKILLS_DIR/context-engineering-kit/SKILL.md" '---
name: context-engineering-kit
description: Toolkit of 12 Claude Code plugins for context engineering — TDD, DDD, SDD (spec-driven development), SADD (architecture decisions), FPF (feature planning), MCP integration, reflexion, kaizen, tech-stack scoping, docs management, code review, and customizable agents. Use when the user wants structured engineering workflows, methodology enforcement, or wants to install NeoLab plugins.
---

# context-engineering-kit

NeoLabHQ toolkit. 12 plugins in `plugins/`: tdd, ddd, sdd, sadd, fpf, mcp, reflexion, kaizen, tech-stack, docs, review, customaize-agent.'

write_skill "$SKILLS_DIR/marketingskills/SKILL.md" '---
name: marketingskills
description: Library of 43 marketing skills by Corey Haines — copywriting, conversion-rate optimization, SEO (programmatic, technical, AI-SEO, audit), paid ads, ad creative, email/cold-email, SMS, social, community, content strategy, customer research, pricing, onboarding, churn prevention, referrals, launch, lead magnets, marketing psychology, popups, paywalls, A/B testing, analytics, product marketing, sales enablement, signup, ASO, schema, free tools, video, image, directory submissions, co-marketing, competitor profiling, prospecting, site architecture, revops, and a marketing plan. Use for any marketing, growth, copy, ad, SEO, or conversion task — load the matching skills/<topic>/SKILL.md.
---

# marketingskills

43 marketing sub-skills under `skills/`.'

write_skill "$SKILLS_DIR/tdd-guard/SKILL.md" '---
name: tdd-guard
description: Automated Test-Driven Development enforcement for Claude Code. Hooks into Edit/Write tool calls to block code changes that violate TDD discipline — no production code without a failing test, no over-implementation, one test at a time. Use when the user wants strict TDD enforcement, to install tdd-guard hooks, configure the validator, or understand TDD violations the guard reports. Supports JavaScript/TypeScript (vitest, jest), Python (pytest), PHP (phpunit), Go.
---

# tdd-guard

Automated TDD enforcement via hooks. Plugin manifest in `plugin/.claude-plugin/`, runtime in `src/`, reporters in `reporters/`.'

write_skill "$SKILLS_DIR/ui-ux-pro-max-skill/SKILL.md" '---
name: ui-ux-pro-max
description: UI/UX design intelligence — 67 styles, 161 palettes, 57 font pairings, 25 chart types, 15 tech stacks (React, Next.js, Vue, Svelte, Astro, SwiftUI, React Native, Flutter, Tailwind, shadcn/ui, Nuxt, Jetpack Compose). Use when the user asks to plan, build, create, design, implement, review, fix, improve, optimize, enhance, or refactor any UI/UX — for websites, landing pages, dashboards, admin panels, e-commerce, SaaS, portfolios, blogs, or mobile apps. Covers buttons, modals, navbars, sidebars, cards, tables, forms, charts. Bundles 7 sub-skills (ui-ux-pro-max, design, design-system, ui-styling, brand, banner-design, slides).
---

# ui-ux-pro-max

7 sub-skills under `.claude/skills/`. Data, scripts, and templates in `src/ui-ux-pro-max/`.'

echo "==> Registering plugins under $PLUGINS_DIR"
ln -sfn "$SKILLS_DIR/ui-ux-pro-max-skill"               "$PLUGINS_DIR/ui-ux-pro-max"
ln -sfn "$SKILLS_DIR/marketingskills"                   "$PLUGINS_DIR/marketing-skills"
ln -sfn "$SKILLS_DIR/tdd-guard/plugin"                  "$PLUGINS_DIR/tdd-guard"
ln -sfn "$SKILLS_DIR/claude-mem"                        "$PLUGINS_DIR/claude-mem"
ln -sfn "$SKILLS_DIR/claude-seo"                        "$PLUGINS_DIR/claude-seo"
ln -sfn "$SKILLS_DIR/frontend-design"                   "$PLUGINS_DIR/frontend-design"
for p in tdd ddd sdd sadd fpf mcp reflexion kaizen tech-stack docs review customaize-agent; do
  ln -sfn "$SKILLS_DIR/context-engineering-kit/plugins/$p" "$PLUGINS_DIR/cek-$p"
done

cat > "$PLUGINS_DIR/.claude-plugin/marketplace.json" <<'JSON'
{
  "name": "local-skills-bundle",
  "owner": {"name": "Local Install", "url": "https://claude.ai/code"},
  "metadata": {"description": "Local marketplace bundling 18 plugins installed from GitHub repositories"},
  "plugins": [
    {"name": "ui-ux-pro-max",       "source": "./ui-ux-pro-max",       "description": "UI/UX design intelligence — 67 styles, 161 palettes, 57 font pairings, 25 charts, 15 stacks.", "version": "2.5.0",  "author": {"name": "nextlevelbuilder"}, "category": "design"},
    {"name": "marketing-skills",    "source": "./marketing-skills",    "description": "43 marketing skills — copy, SEO, CRO, ads, email, growth.",                                  "version": "2.3.0",  "author": {"name": "Corey Haines"},     "category": "marketing"},
    {"name": "tdd-guard",           "source": "./tdd-guard",           "description": "Automated Test-Driven Development enforcement via hooks.",                                    "version": "1.3.0",  "author": {"name": "Nizar Selander"},   "category": "development"},
    {"name": "claude-mem",          "source": "./claude-mem",          "description": "Memory compression system for Claude Code — persist context across sessions.",               "version": "13.4.0", "author": {"name": "Alex Newman"},      "category": "productivity"},
    {"name": "claude-seo",          "source": "./claude-seo",          "description": "Comprehensive SEO analysis plugin — 25 sub-skills, 18 sub-agents, 7 MCP extensions.",         "version": "2.0.0",  "author": {"name": "AgriciDaniel"},     "category": "marketing"},
    {"name": "frontend-design",     "source": "./frontend-design",     "description": "Create distinctive, production-grade frontend interfaces with high design quality.",          "author": {"name": "Anthropic"},        "category": "design"},
    {"name": "cek-tdd",             "source": "./cek-tdd",             "description": "Test-driven development commands, anti-patterns, and testing subagent skills.",               "version": "3.0.0",  "author": {"name": "NeoLabHQ"},         "category": "development"},
    {"name": "cek-ddd",             "source": "./cek-ddd",             "description": "Domain-driven design workflow.",                                                              "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-sdd",             "source": "./cek-sdd",             "description": "Spec-driven development workflow.",                                                           "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-sadd",            "source": "./cek-sadd",            "description": "Software architecture decision documentation (ADRs).",                                        "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-fpf",             "source": "./cek-fpf",             "description": "Feature planning framework.",                                                                 "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-mcp",             "source": "./cek-mcp",             "description": "MCP server integration helpers.",                                                             "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-reflexion",       "source": "./cek-reflexion",       "description": "Self-reflection loops for Claude Code.",                                                      "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-kaizen",          "source": "./cek-kaizen",          "description": "Continuous-improvement workflows.",                                                           "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-tech-stack",      "source": "./cek-tech-stack",      "description": "Tech-stack scoping and selection.",                                                           "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-docs",            "source": "./cek-docs",            "description": "Documentation workflow plugin.",                                                              "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-review",          "source": "./cek-review",          "description": "Code review workflow plugin.",                                                                "author": {"name": "NeoLabHQ"}, "category": "development"},
    {"name": "cek-customaize-agent","source": "./cek-customaize-agent","description": "Customizable agent definitions.",                                                             "author": {"name": "NeoLabHQ"}, "category": "development"}
  ]
}
JSON

echo
echo "============================================================"
echo "  Installation complete."
echo "============================================================"
echo
echo "Skills installed (verify with: ls ~/.claude/skills/):"
ls "$SKILLS_DIR" | sed 's/^/  /'
echo
echo "Disk used: $(du -sh "$SKILLS_DIR" | cut -f1) (skills)  /  $(du -sh "$HOME/.claude/plugins" | cut -f1) (plugins)"
echo
echo "To activate plugins inside Claude Code, run these slash commands:"
echo
echo "  /plugin marketplace add ~/.claude/plugins/marketplaces/local"
echo "  /plugin install ui-ux-pro-max@local-skills-bundle"
echo "  /plugin install claude-seo@local-skills-bundle"
echo "  /plugin install marketing-skills@local-skills-bundle"
echo "  /plugin install tdd-guard@local-skills-bundle"
echo "  /plugin install claude-mem@local-skills-bundle"
echo "  /plugin install frontend-design@local-skills-bundle"
echo "  /plugin install cek-tdd@local-skills-bundle           # and other cek-* names"
echo
echo "Skills are picked up automatically — no further action needed."
