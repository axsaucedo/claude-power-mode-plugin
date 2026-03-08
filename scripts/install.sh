#!/bin/bash
# install.sh — Build the Power Mode overlay and configure Claude Code hooks

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"

echo "🔥 Installing Claude Power Mode..."
echo ""

# Check for Swift
if ! command -v swift &> /dev/null; then
    echo "❌ Swift is required. Install Xcode or Xcode Command Line Tools."
    echo "   Run: xcode-select --install"
    exit 1
fi

# Build the overlay
echo "📦 Building overlay app..."
cd "$PLUGIN_ROOT/native/macos"
swift build -c release
echo "✅ Build successful"
echo ""

# Make scripts executable
chmod +x "$PLUGIN_ROOT/scripts/"*.sh

# Show instructions for plugin installation
echo "📋 To install as a Claude Code plugin:"
echo "   claude --plugin-dir $PLUGIN_ROOT"
echo ""
echo "   Or add to your project's .claude/plugins.json:"
echo "   { \"plugins\": [\"$PLUGIN_ROOT\"] }"
echo ""
echo "🎮 To start manually:"
echo "   $PLUGIN_ROOT/scripts/start.sh"
echo ""
echo "🔥 Power Mode installed successfully!"
