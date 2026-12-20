#!/usr/bin/env bash
#
# set-topics.sh
#
# Applies a curated set of GitHub topics to charles2ke's repositories using
# the GitHub CLI. Topics are metadata, not files, so this script exists to
# make that one-time (or re-runnable) operation reviewable and repeatable
# instead of requiring a manual visit to each repo's settings UI.
#
# Usage:
#   scripts/set-topics.sh [--dry-run] [repo-name]
#
# Examples:
#   scripts/set-topics.sh --dry-run          # preview all changes, no API calls
#   scripts/set-topics.sh                     # apply topics to every repo below
#   scripts/set-topics.sh --dry-run Nakshatra # preview a single repo
#   scripts/set-topics.sh Nakshatra           # apply to a single repo
#
# Requires:
#   - Bash 4 or later.
#   - For non-dry runs, GitHub CLI (`gh`) installed and authenticated
#     (`gh auth login`) with a token that has the `public_repo` scope (or
#     `repo` for private repos).
#
# Environment variables:
#   OWNER   GitHub owner/org whose repos will be updated (default: charles2ke)

set -euo pipefail

OWNER="${OWNER:-charles2ke}"

# Repo -> space-separated list of topics. Keep this list readable and easy to
# edit; add/remove entries here to change what gets applied. The API call
# replaces a repo's whole topic list, so each entry keeps the topics already
# set on GitHub and appends the suggested ones (GitHub allows at most 20).
declare -A REPO_TOPICS=(
  ["5-Mins"]="alerts catastrophe disaster safe disaster-alerts early-warning emergency-preparedness public-safety whatsapp privacy-first pwa javascript"
  ["Advantage"]="insurance insurance-analytics insurance-claims insurance-company insurance-pricing insurtech policy-management claims-management react typescript vite"
  ["Aero"]="aerospace aerospace-engineering aerodynamics orbital-mechanics rocketry atmosphere-model nasa-api scientific-computing mcp python"
  ["Agent-Chaos-Monkey"]="agent-evaluation ai-agents ai-safety azure-ai chaos-engineering copilot-studio evals llm mcp prompt-injection reliability-engineering resilience-testing fault-injection dotnet csharp react"
  ["Basa"]="dashboard elderly-care health healthcare offline-first elder-care caregiving family-care indexeddb html javascript"
  ["Beat-It"]="cancer cancer-classification cancer-data cancer-detection cancer-genomics cancer-imaging-research cancer-research oncology clinical-trials health-information medical-research static-site javascript"
  ["Charles2ke"]="profile profile-readme github-profile github-actions github-pages automation python"
  ["Crabs"]="openclaw visa-appointment schengen-visa appointment-checker monitoring notifications telegram-bot python"
  ["GitDB"]="database github git git-as-a-database version-control data-storage fastapi python"
  ["Glue"]="philatelic-heritage philately stamps stamp-collection collection-manager browser-app javascript"
  ["GraphQL"]="api api-engineering apollo-server graphql express microservices nodejs fintech reference-implementation javascript"
  ["Heal"]="better earth world wellbeing mental-health mindfulness breathing-exercises sustainable-development-goals offline-first pwa privacy javascript"
  ["Jarvis"]="artificial-intelligence bot companion superintelligence personal-assistant virtual-assistant cli terminal offline python"
  ["Legacy"]="legacy digital-legacy memoir life-story content-moderation consent nodejs express sqlite"
  ["Message-Flow"]="chain-of-responsibility csharp design-patterns dotnet java software-architecture software-design middleware pipeline library python typescript"
  ["Nakshatra"]="dotnet ecommerce ecommerce-platform ecommerce-website kafka microservices multi-vendor marketplace api-gateway aspnet-core csharp react docker"
  ["Night-Sky"]="astronomy astronomy-api astronomy-data-analysis astronomy-library astronomy-picture astronomy-picture-of-the-day astronomy-software mcp model-context-protocol stargazing sky-map star-chart planetarium d3 javascript"
  ["Open-Baby-Model"]="ai llm model rag retrieval-augmented-generation private-ai document-qa self-hosted privacy typescript"
  ["Open-Card"]="card payment-gateway payment-integration payment-processing payments payments-platform card-network fintech open-source mcp nodejs javascript"
  ["Open-Design-Patterns"]="design-patterns software-architecture software-design typescript gang-of-four gof-patterns object-oriented-programming interview-preparation copilot-skills react"
  ["Open-Enterprise-Force"]="crm crm-integration crm-platform crm-system enterprise enterprise-ai erp erp-application erp-business-technology-platform-btp erp-integration workflow workflow-automation agentic-ai ai-agents postgresql typescript"
  ["Open-Farming"]="farming organic organic-farming agriculture gardening sustainable-agriculture beginners-guide html"
  ["Open-Mail"]="email mail email-server webmail self-hosted smtp imap caldav docker golang"
  ["Open-Philanthropy"]="ngo nonprofit npo philanthropy volunteering charity social-impact volunteer-opportunities python"
  ["Open-Portfolio-Watcher"]="finance investing personal-finance portfolio portfolio-template portfolio-tracker stock-screener dcf-valuation investment-research price-alerts fintech react typescript"
  ["Open-Recorder"]="record recorder recording voice voice-agent voice-ai voice-assistant voice-recognition speech-to-text transcription web-speech-api note-taking markdown javascript"
  ["Open-Tax-Break"]="fintech tax-calculator taxation typescript income-tax india-tax form-26as personal-finance react express sqlite"
  ["Open-Trading"]="electron fintech pwa stock-market trading-deployment-kit trading-servers trading-toolkit paper-trading stock-trading-simulator investing education javascript"
  ["Open-Workflows"]="automation autonomous-agents cloud-flow cloud-flows flow workflow workflow-automation ai-agents workflow-builder kubernetes javascript"
  ["Pixel"]="fastapi gitdb github photo-album pwa python self-hosted photo-gallery video-streaming media-server privacy docker"
  ["platform-shared"]="platform shared platform-engineering shared-services authentication notifications user-profile express nodejs typescript"
  ["SI"]="artificial-intelligence artificial-intelligence-algorithms superintelligence superintelligence-research ai-platform llm rag ai-agents model-gateway llm-evaluation prompt-engineering local-first fastapi python"
  ["Social"]="social social-media social-media-automation social-network social-network-analysis social-media-management content-scheduling self-hosted nextjs postgresql docker mcp"
  ["TIT-OS"]="agent agent-skills agentic agentic-ai agents operating-system operations orchestration orchestration-systems os agent-runtime ai-agents supervision mcp python"
  ["TITO"]="algorithm algorithms algorithms-and-data-structures algorithms-datastructures scheduler scheduling tito batch-scheduling job-queue queue python"
  ["TITO-Docs"]="collaboration docs editing editor notes pdf-generation printing word collaborative-editing real-time-collaboration yjs crdt self-hosted websocket react typescript"
  ["Travel"]="html static-site travel itinerary trip-planner city-breaks interactive-map javascript"
  ["Workout"]="fitness health-fitness javascript workout-tracker workout-plan exercise training-plan pwa capacitor"
  ["X-Big-Brother"]="bigboss network network-security networktracker networktraffic networktrafficanalysis networktroubleshooting watch privacy data-usage app-permissions android ios capacitor react typescript"
)

# Preserve a stable, readable iteration order regardless of associative-array
# hashing order.
REPO_ORDER=(
  "5-Mins"
  "Advantage"
  "Aero"
  "Agent-Chaos-Monkey"
  "Basa"
  "Beat-It"
  "Charles2ke"
  "Crabs"
  "GitDB"
  "Glue"
  "GraphQL"
  "Heal"
  "Jarvis"
  "Legacy"
  "Message-Flow"
  "Nakshatra"
  "Night-Sky"
  "Open-Baby-Model"
  "Open-Card"
  "Open-Design-Patterns"
  "Open-Enterprise-Force"
  "Open-Farming"
  "Open-Mail"
  "Open-Philanthropy"
  "Open-Portfolio-Watcher"
  "Open-Recorder"
  "Open-Tax-Break"
  "Open-Trading"
  "Open-Workflows"
  "Pixel"
  "platform-shared"
  "SI"
  "Social"
  "TIT-OS"
  "TITO"
  "TITO-Docs"
  "Travel"
  "Workout"
  "X-Big-Brother"
)

DRY_RUN=0
TARGET_REPO=""

for arg in "$@"; do
  case "$arg" in
    --dry-run)
      DRY_RUN=1
      ;;
    -h|--help)
      sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      if [[ -n "$TARGET_REPO" ]]; then
        echo "Error: multiple repo names provided ('$TARGET_REPO' and '$arg')." >&2
        exit 1
      fi
      TARGET_REPO="$arg"
      ;;
  esac
done

check_prerequisites() {
  if ! command -v gh >/dev/null 2>&1; then
    echo "Error: GitHub CLI ('gh') is not installed. Install it from https://cli.github.com/ and try again." >&2
    exit 1
  fi

  if ! gh auth status >/dev/null 2>&1; then
    echo "Error: 'gh' is not authenticated. Run 'gh auth login' (with the 'public_repo' scope) and try again." >&2
    exit 1
  fi
}

# Normalises a topic to GitHub's requirements: lowercase, and validates length.
# GitHub topic names must be <= 50 characters.
validate_topic() {
  local topic="$1"
  local normalized="${topic,,}"

  if [[ ${#normalized} -gt 50 ]]; then
    echo "Error: topic '${topic}' exceeds GitHub's 50 character limit." >&2
    return 1
  fi

  if [[ ! "$normalized" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]]; then
    echo "Error: topic '${topic}' contains invalid characters (only lowercase letters, digits and hyphens are allowed)." >&2
    return 1
  fi

  echo "$normalized"
}

apply_topics_for_repo() {
  local repo="$1"
  local topics="${REPO_TOPICS[$repo]:-}"
  local normalized_topics=()
  local topic
  local normalized

  if [[ -z "$topics" ]]; then
    echo "FAIL  ${OWNER}/${repo}: no topics configured"
    return 1
  fi

  for topic in $topics; do
    if ! normalized=$(validate_topic "$topic"); then
      echo "FAIL  ${OWNER}/${repo}: invalid topic '${topic}'"
      return 1
    fi
    normalized_topics+=("$normalized")
  done

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "DRY-RUN ${OWNER}/${repo}: would set topics -> ${normalized_topics[*]}"
    return 0
  fi

  local gh_args=(api --method PUT "repos/${OWNER}/${repo}/topics")
  for normalized in "${normalized_topics[@]}"; do
    gh_args+=(-f "names[]=${normalized}")
  done

  if gh "${gh_args[@]}" >/dev/null; then
    echo "OK    ${OWNER}/${repo}: topics set -> ${normalized_topics[*]}"
    return 0
  else
    echo "FAIL  ${OWNER}/${repo}: gh api call failed"
    return 1
  fi
}

main() {
  if [[ "$DRY_RUN" -eq 0 ]]; then
    check_prerequisites
  fi

  local repos=()
  if [[ -n "$TARGET_REPO" ]]; then
    if [[ -z "${REPO_TOPICS[$TARGET_REPO]+set}" ]]; then
      echo "Error: unknown repo '${TARGET_REPO}'. Known repos: ${REPO_ORDER[*]}" >&2
      exit 1
    fi
    repos=("$TARGET_REPO")
  else
    repos=("${REPO_ORDER[@]}")
  fi

  local failures=0
  for repo in "${repos[@]}"; do
    if ! apply_topics_for_repo "$repo"; then
      failures=$((failures + 1))
    fi
  done

  if [[ "$failures" -gt 0 ]]; then
    echo "Completed with ${failures} failure(s)." >&2
    exit 1
  fi

  echo "Completed successfully."
}

main
