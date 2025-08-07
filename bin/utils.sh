#!/bin/bash

# Shared utilities for buildpack scripts
# This file should be sourced by other scripts

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1" >&2
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" >&2
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Function to calculate days since a given date
calculate_days_since() {
    local date_string=$1
    local current_date=$(date -u +"%Y-%m-%d %H:%M:%S")

    # Convert dates to seconds since epoch and calculate difference
    local date_seconds=$(date -u -d "$date_string" +%s 2>/dev/null || date -u -j -f "%Y-%m-%d %H:%M:%S" "$date_string" +%s 2>/dev/null)
    local current_seconds=$(date -u -d "$current_date" +%s 2>/dev/null || date -u -j -f "%Y-%m-%d %H:%M:%S" "$current_date" +%s 2>/dev/null)

    if [ -n "$date_seconds" ] && [ -n "$current_seconds" ]; then
        local diff_seconds=$((current_seconds - date_seconds))
        local diff_days=$((diff_seconds / 86400))
        echo "$diff_days"
    else
        echo "0"
    fi
}

# Function to extract buildpack name from shorthand
get_buildpack_name() {
    local shorthand=$1
    echo "$shorthand" | sed 's|heroku/||'
}

# Function to get the project root directory
get_project_root() {
    local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    echo "$(cd "$script_dir/.." && pwd)"
}

# Function to check if required tools are available
check_dependencies() {
    local missing_tools=()

    if ! command -v jq &> /dev/null; then
        missing_tools+=("jq")
    fi

    if ! command -v curl &> /dev/null; then
        missing_tools+=("curl")
    fi

    if ! command -v heroku &> /dev/null; then
        missing_tools+=("heroku CLI")
    fi

    if [ ${#missing_tools[@]} -ne 0 ]; then
        print_error "Missing required tools: ${missing_tools[*]}"
        print_error "Please install the missing tools and try again."
        exit 1
    fi
}

# Function to create a JSON entry for a buildpack
create_buildpack_json_entry() {
    local name="$1"
    local type="$2"
    local timestamp="$3"
    local days_since="$4"

    jq -n \
        --arg name "$name" \
        --arg type "$type" \
        --arg timestamp "$timestamp" \
        --argjson days_since "$days_since" \
        '{
            name: $name,
            type: $type,
            timestamp: $timestamp,
            days_since_release: $days_since
        }'
}
