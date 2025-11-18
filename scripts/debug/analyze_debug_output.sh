#!/bin/bash

# Script to analyze Flutter debug output and extract sync-related logs

DEBUG_FILE="${DEBUG_LOG_FILE:-flutter_debug_output.log}"

if [ ! -f "$DEBUG_FILE" ]; then
    echo "❌ Debug file not found: $DEBUG_FILE"
    echo "💡 Run the Flutter app first with: ./run_flutter_with_debug.sh"
    exit 1
fi

echo "🔍 Analyzing debug output from: $DEBUG_FILE"
echo ""

echo "📊 === SYNC PROCESS SUMMARY ==="
echo ""

echo "🚀 Main Sync Process:"
grep "🚀 \[SYNC DEBUG\]" "$DEBUG_FILE" | head -20

echo ""
echo "🏢 Booth Sync Process:"
grep "🏢 \[SYNC DEBUG\]" "$DEBUG_FILE" | head -20

echo ""
echo "🔄 Item Sync Process:"
grep "🔄 \[SYNC DEBUG\]" "$DEBUG_FILE" | head -20

echo ""
echo "🗄️ Database Operations:"
grep "🗄️ \[DB DEBUG\]" "$DEBUG_FILE" | head -20

echo ""
echo "📊 Pending Data Counts:"
grep "📊 \[SYNC DEBUG\]" "$DEBUG_FILE" | head -10

echo ""
echo "❌ Errors and Issues:"
grep "❌ \[SYNC DEBUG\]" "$DEBUG_FILE" | head -10

echo ""
echo "⚠️ Warnings:"
grep "⚠️ \[SYNC DEBUG\]" "$DEBUG_FILE" | head -10

echo ""
echo "✅ Success Messages:"
grep "✅ \[SYNC DEBUG\]" "$DEBUG_FILE" | head -10

echo ""
echo "🔍 === DETAILED ANALYSIS ==="
echo ""

echo "📈 Total sync attempts:"
grep -c "Starting sync process" "$DEBUG_FILE"

echo "📈 Total booth syncs:"
grep -c "Booth sync completed" "$DEBUG_FILE"

echo "📈 Total item syncs:"
grep -c "Item sync completed" "$DEBUG_FILE"

echo "📈 Total errors:"
grep -c "❌ \[SYNC DEBUG\]" "$DEBUG_FILE"

echo ""
echo "🎯 === KEY FINDINGS ==="
echo ""

# Check for common issues
if grep -q "No auth token available" "$DEBUG_FILE"; then
    echo "❌ ISSUE: Authentication token missing!"
fi

if grep -q "Booth has no server ID" "$DEBUG_FILE"; then
    echo "❌ ISSUE: Booths not synced before items!"
fi

if grep -q "Network error" "$DEBUG_FILE"; then
    echo "❌ ISSUE: Network connectivity problems!"
fi

if grep -q "Unauthorized" "$DEBUG_FILE"; then
    echo "❌ ISSUE: Authentication failed!"
fi

if grep -q "Forbidden" "$DEBUG_FILE"; then
    echo "❌ ISSUE: Permission denied!"
fi

echo ""
echo "📋 === FULL DEBUG LOG ==="
echo "To see the complete debug output, run:"
echo "cat $DEBUG_FILE | grep '\[SYNC DEBUG\]'"
echo ""
echo "To see only errors, run:"
echo "cat $DEBUG_FILE | grep '❌'"
