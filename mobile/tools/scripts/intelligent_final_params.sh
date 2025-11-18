#!/bin/bash

# ExpoScholar Flutter Code Quality Tool: Intelligent Final Parameters Fixer
# This script groups issues by file and line, then applies all fixes to each line at once

# Enable strict error handling
set -e

echo "🚀 Starting INTELLIGENT final parameters fix with line grouping..."
echo "=================================================================="

# Get all prefer_final_parameters issues with exact positions
# CRITICAL: Force fresh analysis to avoid stale data
echo "🔄 Running fresh flutter analyze to avoid stale data..."
flutter clean > /dev/null 2>&1
set +e  # Temporarily disable set -e for flutter analyze
issues=$(flutter analyze --no-fatal-infos 2>/dev/null | grep "prefer_final_parameters")
set -e  # Re-enable set -e


if [ -z "$issues" ]; then
    echo "✅ No prefer_final_parameters issues found!"
    exit 0
fi

total_issues=$(echo "$issues" | wc -l)
echo "📊 Found $total_issues prefer_final_parameters issues"
echo

# Group issues by file and line number
echo "🔍 Grouping issues by file and line..."
grouped_issues=$(echo "$issues" | awk '{
    # Parse: info • The parameter '\''param'\'' should be final • file.dart:line:column • prefer_final_parameters
    if (match($0, /The parameter '\''([^'\'']+)'\'' should be final.* ([^:]+):([0-9]+):([0-9]+)/, arr)) {
        param = arr[1]
        file_path = arr[2]
        line_num = arr[3]
        file_line = file_path ":" line_num
        params[file_line] = params[file_line] param ","
    }
} END {
    for (file_line in params) {
        gsub(/,$/, "", params[file_line])
        print file_line "|" params[file_line]
    }
}' | sort)

echo "📋 Grouped into $(echo "$grouped_issues" | wc -l) unique file:line combinations"
echo

processed=0
successful=0
failed=0

# Process each grouped issue
while IFS='|' read -r file_line params; do
    processed=$((processed + 1))
    file_path=$(echo "$file_line" | cut -d: -f1)
    line_num=$(echo "$file_line" | cut -d: -f2)
    
    echo "🔧 Processing: $file_line (parameters: $params) [$processed/$(echo "$grouped_issues" | wc -l)]"
    
    # CRITICAL SAFETY CHECK: Validate file path and line number
    if [ ! -f "$file_path" ]; then
        echo "  🚨 CRITICAL ERROR: File not found: $file_path"
        echo "  🚨 This indicates a parsing error in the script!"
        echo "  🚨 Stopping immediately to prevent data corruption!"
        exit 1
    fi
    
    if ! [[ "$line_num" =~ ^[0-9]+$ ]]; then
        echo "  🚨 CRITICAL ERROR: Invalid line number: $line_num"
        echo "  🚨 This indicates a parsing error in the script!"
        echo "  🚨 Stopping immediately to prevent data corruption!"
        exit 1
    fi
    
    
    # CRITICAL SAFETY CHECK: Validate line exists in file
    total_lines=$(wc -l < "$file_path")
    if [ "$line_num" -gt "$total_lines" ] || [ "$line_num" -lt 1 ]; then
        echo "  🚨 CRITICAL ERROR: Line $line_num does not exist in file (has $total_lines lines)"
        echo "  🚨 This indicates a parsing error in the script!"
        echo "  🚨 Stopping immediately to prevent data corruption!"
        exit 1
    fi
    
    # Get the line content
    line_content=$(sed -n "${line_num}p" "$file_path")
    
    # Create backup
    cp "$file_path" "$file_path.backup"
    
    # Get baseline analysis BEFORE making changes
    set +e  # Temporarily disable set -e for flutter analyze
    baseline_analysis=$(flutter analyze --no-fatal-infos "$file_path" 2>&1)
    # Don't re-enable set -e yet
    
    # Apply fixes for all parameters on this line
    IFS=',' read -ra param_array <<< "$params"
    for param in "${param_array[@]}"; do
        param=$(echo "$param" | xargs) # trim whitespace
        if [ -n "$param" ]; then
            echo "  🎯 Fixing parameter: $param"
            
            # Apply the same sed commands for each parameter
            sed -i "${line_num}s/\(List<[^>]*>\|Map<[^>]*>\|String\|int\|double\|bool\|DateTime\|Object\|Function([^)]*)\|[A-Z][a-zA-Z0-9]*\)\([?]*\) ${param}/final \1\2 ${param}/" "$file_path"
            
            # If the above didn't match, try without type (for inferred types)
            if ! sed -n "${line_num}p" "$file_path" | grep -q "final ${param}\|, final ${param}\|( final ${param}"; then
                sed -i "${line_num}s/, \(${param}\)/, final \1/" "$file_path"
                sed -i "${line_num}s/(\(${param}\)/(final \1/" "$file_path"
            fi
        fi
    done
    
    # Run flutter analyze AFTER making changes
    echo "  🔧 Running flutter analyze to validate changes..."
    set +e  # Temporarily disable set -e for flutter analyze
    post_change_analysis=$(flutter analyze --no-fatal-infos "$file_path" 2>&1)
    analyze_exit_code=$?
    # Don't re-enable set -e yet - keep it disabled for the rest of this iteration
    if [ $analyze_exit_code -ne 0 ]; then
        echo "  ❌ Flutter analyze failed - reverting changes"
        mv "$file_path.backup" "$file_path"
        failed=$((failed + 1))
        echo "  ⏭️  Skipping to next issue"
        echo
        # Skip the rest of the loop iteration by setting a flag
        skip_rest=true
    else
        skip_rest=false
    fi
    
    # Only proceed with validation if flutter analyze succeeded
    if [ "$skip_rest" = "false" ]; then
    
    # Validate syntax - check if we introduced NEW errors by comparing baseline vs post-change
    baseline_errors=$(echo "$baseline_analysis" | grep -c "error •" 2>/dev/null)
    post_change_errors=$(echo "$post_change_analysis" | grep -c "error •" 2>/dev/null)
    
    # Handle case where grep -c returns nothing
    baseline_errors=${baseline_errors:-0}
    post_change_errors=${post_change_errors:-0}
    
    
        if [ "$post_change_errors" -gt "$baseline_errors" ]; then
            echo "  ❌ Syntax error introduced - reverting changes"
            echo "  📊 Baseline errors: $baseline_errors, Post-change errors: $post_change_errors"
            mv "$file_path.backup" "$file_path"
            failed=$((failed + 1))
            echo "  ⏭️  Skipping to next issue"
            echo
        else
            # Check if any of the prefer_final_parameters issues on this line were actually fixed
            remaining_issues=$(echo "$post_change_analysis" | grep -c "${file_path}:${line_num}.*prefer_final_parameters" 2>/dev/null || echo "0")
            # Ensure remaining_issues is a valid integer
            remaining_issues=$(echo "$remaining_issues" | tr -d '\n' | grep -E '^[0-9]+$' || echo "0")
            if [ "$remaining_issues" -gt 0 ]; then
                echo "  ⚠️  Some issues still exist - sed commands may not be working for this pattern"
                echo "  🔍 Line content: $line_content"
                echo "  🎯 Parameters: $params"
                echo "  🚨 CRITICAL: Script is not fixing issues. Stopping to prevent infinite loop."
                exit 1
            else
                echo "  ✅ Applied fixes successfully for all parameters"
                rm "$file_path.backup"
                successful=$((successful + 1))
            fi
        fi
    fi
    
    # Re-enable set -e for the next iteration
    set -e
    
    echo
done <<< "$grouped_issues"

echo "🔍 Running final analysis to count remaining issues..."
set +e  # Temporarily disable set -e for flutter analyze
remaining=$(flutter analyze --no-fatal-infos 2>/dev/null | grep "prefer_final_parameters" | wc -l)
set -e  # Re-enable set -e
remaining=${remaining:-0}
echo "📈 Final Results:"
echo "  🎯 Processed: $processed unique file:line combinations"
echo "  ✅ Successful fixes: $successful"
echo "  ❌ Failed fixes: $failed"
echo "  🎯 Remaining prefer_final_parameters issues: $remaining"

# CRITICAL SAFETY: Clean up backup files only if script completed successfully
echo "🧹 Cleaning up backup files..."
find . -name "*.backup" -delete
echo "✅ Script completed successfully!"
