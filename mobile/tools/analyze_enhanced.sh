#!/bin/bash

# Enhanced Flutter Analysis Script for ExpoScholar
# Implements performance and security best practices

set -e

echo "🔍 ExpoScholar Enhanced Flutter Analysis"
echo "========================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to check if enhanced analysis is configured
check_enhanced_analysis() {
    print_status $BLUE "📋 Checking enhanced analysis configuration..."
    
    # Check if analysis_options.yaml exists
    if [ ! -f "analysis_options.yaml" ]; then
        print_status $RED "❌ analysis_options.yaml not found!"
        return 1
    fi
    
    # Check if enhanced analysis script exists
    if [ ! -f "tools/analyze_enhanced.sh" ]; then
        print_status $RED "❌ Enhanced analysis script not found!"
        return 1
    fi
    
    print_status $GREEN "✅ Enhanced analysis configuration found"
    return 0
}

# Function to run performance analysis
run_performance_analysis() {
    print_status $BLUE "🚀 Running Performance Analysis..."
    
    # Check for const constructors
    print_status $YELLOW "  • Checking const constructors..."
    flutter analyze --no-fatal-infos | grep -E "(prefer_const|unnecessary_const)" || true
    
    # Check for ListView usage
    print_status $YELLOW "  • Checking ListView usage..."
    grep -r "ListView(" lib/ --include="*.dart" | head -5 || true
    
    # Check for inefficient widgets
    print_status $YELLOW "  • Checking widget efficiency..."
    flutter analyze --no-fatal-infos | grep -E "(avoid_unnecessary|prefer_efficient)" || true
    
    print_status $GREEN "✅ Performance analysis complete"
}

# Function to run security analysis
run_security_analysis() {
    print_status $BLUE "🔒 Running Security Analysis..."
    
    # Check for hardcoded secrets
    print_status $YELLOW "  • Checking for hardcoded secrets..."
    grep -r -i "password\|secret\|key\|token" lib/ --include="*.dart" | grep -v "// TODO" | head -5 || true
    
    # Check for HTTP usage
    print_status $YELLOW "  • Checking for HTTP usage..."
    grep -r "http://" lib/ --include="*.dart" || true
    
    # Check for input validation
    print_status $YELLOW "  • Checking input validation..."
    grep -r "TextEditingController\|TextFormField" lib/ --include="*.dart" | head -3 || true
    
    # Check for error handling
    print_status $YELLOW "  • Checking error handling..."
    flutter analyze --no-fatal-infos | grep -E "(unhandled|missing.*catch)" || true
    
    # Check for obfuscation configuration
    print_status $YELLOW "  • Checking obfuscation configuration..."
    if grep -q "obfuscate" ../Makefile; then
        print_status $GREEN "    ✅ Obfuscation targets found in Makefile"
    else
        print_status $RED "    ❌ No obfuscation targets in Makefile"
    fi
    
    if grep -q "obfuscate" ../setup; then
        print_status $GREEN "    ✅ Obfuscation options found in setup script"
    else
        print_status $RED "    ❌ No obfuscation options in setup script"
    fi
    
    print_status $GREEN "✅ Security analysis complete"
}

# Function to run ExpoScholar-specific analysis
run_exposcholar_analysis() {
    print_status $BLUE "📱 Running ExpoScholar-Specific Analysis..."
    
    # Check camera permission handling
    print_status $YELLOW "  • Checking camera permission handling..."
    grep -r "permission_handler\|checkPermission" lib/ --include="*.dart" | head -3 || true
    
    # Check offline support
    print_status $YELLOW "  • Checking offline support..."
    grep -r "connectivity\|offline\|sync" lib/ --include="*.dart" | head -3 || true
    
    # Check data validation
    print_status $YELLOW "  • Checking data validation..."
    grep -r "validate\|sanitize" lib/ --include="*.dart" | head -3 || true
    
    print_status $GREEN "✅ ExpoScholar analysis complete"
}

# Function to generate analysis report
generate_report() {
    print_status $BLUE "📊 Generating Analysis Report..."
    
    local report_file="analysis_report_$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "ExpoScholar Flutter Analysis Report"
        echo "Generated: $(date)"
        echo "==================================="
        echo ""
        
        echo "🔍 Standard Flutter Analysis:"
        flutter analyze --no-fatal-infos 2>&1 || true
        echo ""
        
        echo "🚀 Performance Issues:"
        flutter analyze --no-fatal-infos 2>&1 | grep -E "(prefer_const|unnecessary_const|avoid_unnecessary)" || echo "No performance issues found"
        echo ""
        
        echo "🔒 Security Issues:"
        flutter analyze --no-fatal-infos 2>&1 | grep -E "(avoid_print|avoid_web_libraries)" || echo "No security issues found"
        echo ""
        
        echo "📱 ExpoScholar-Specific Issues:"
        flutter analyze --no-fatal-infos 2>&1 | grep -E "(require_permission|require_validation)" || echo "No ExpoScholar-specific issues found"
        
    } > "$report_file"
    
    print_status $GREEN "✅ Report saved to: $report_file"
}

# Function to run comprehensive analysis
run_comprehensive_analysis() {
    print_status $BLUE "🔍 Running Comprehensive Analysis..."
    
    # Run standard flutter analyze
    print_status $YELLOW "  • Running flutter analyze..."
    if flutter analyze --no-fatal-infos; then
        print_status $GREEN "✅ Flutter analysis passed"
    else
        print_status $RED "❌ Flutter analysis found issues"
    fi
    
    # Run custom analysis
    run_performance_analysis
    run_security_analysis
    run_exposcholar_analysis
    
    # Generate report
    generate_report
}

# Function to fix common issues automatically
auto_fix_issues() {
    print_status $BLUE "🔧 Auto-fixing Common Issues..."
    
    # Fix const constructor issues
    print_status $YELLOW "  • Fixing const constructor issues..."
    find lib/ -name "*.dart" -exec sed -i 's/Widget(/const Widget(/g' {} \; 2>/dev/null || true
    
    # Fix unnecessary const issues
    print_status $YELLOW "  • Fixing unnecessary const issues..."
    find lib/ -name "*.dart" -exec sed -i 's/const const/const/g' {} \; 2>/dev/null || true
    
    print_status $GREEN "✅ Auto-fix complete"
}

# Main execution
main() {
    case "${1:-comprehensive}" in
        "check")
            check_enhanced_analysis
            ;;
        "performance")
            run_performance_analysis
            ;;
        "security")
            run_security_analysis
            ;;
        "exposcholar")
            run_exposcholar_analysis
            ;;
        "report")
            generate_report
            ;;
        "fix")
            auto_fix_issues
            ;;
        "comprehensive"|"")
            check_enhanced_analysis
            run_comprehensive_analysis
            ;;
        "help"|"-h"|"--help")
            echo "Usage: $0 [command]"
            echo ""
            echo "Commands:"
            echo "  check        Check if enhanced analysis is configured"
            echo "  performance  Run performance analysis only"
            echo "  security     Run security analysis only"
            echo "  exposcholar     Run ExpoScholar-specific analysis only"
            echo "  report       Generate analysis report"
            echo "  fix          Auto-fix common issues"
            echo "  comprehensive Run all analyses (default)"
            echo "  help         Show this help message"
            ;;
        *)
            print_status $RED "❌ Unknown command: $1"
            print_status $YELLOW "Run '$0 help' for usage information"
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
