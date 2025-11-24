// UI screen: Debug Log Screen
//    Copyright (C) 2025 ExpoScholar contributors
//
//    This program is free software; you can redistribute it and/or
//    modify it under the terms of the GNU General Public License as
//    published by the Free Software Foundation; either version 3, or
//    (at your option) any later version.
//
//    This program is distributed in the hope that it will be useful,
//    but WITHOUT ANY WARRANTY; without even the implied warranty of
//    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
//    General Public License for more details.
//
//    You should have received a copy of the GNU General Public License
//    along with this program; if not, write to the Free Software
//    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//    02111-1307, USA.
//
//    See also https://www.gnu.org/licenses/gpl.html
//
//    IMPORTANT: This software includes additional non-commercial use
//    restrictions. See the LICENSE file for complete terms.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/logger.dart';

/// Professional debug log viewer screen.
///
/// Displays all log messages with color coding, timestamps, and clear/refresh
/// functionality. Only available in debug builds.
class DebugLogScreen extends StatefulWidget {
  /// Creates a new [DebugLogScreen].
  const DebugLogScreen({super.key});

  @override
  State<DebugLogScreen> createState() => _DebugLogScreenState();
}

class _DebugLogScreenState extends State<DebugLogScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String _filterText = '';
  
  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }
  
  void _refreshLogs() {
    setState(() {});
    _scrollToBottom();
  }
  
  void _clearLogs(final BuildContext context) {
    showDialog(
      context: context,
      builder: (final dialogContext) => AlertDialog(
        title: const Text('Clear All Logs?'),
        content: const Text(
          'This will delete all log entries. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Logger.clearLogs();
              setState(() {});
              Navigator.of(dialogContext).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
  
  void _copyAllLogs(final BuildContext context) {
    final logs = Logger.getLogs();
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No logs to copy')),
      );
      return;
    }
    
    // Build full log text
    final buffer = StringBuffer()
      ..write(logs.map((final log) =>
        '[${log.formattedTime}] [${log.level}]\n'
        '${log.message}\n'
        '${log.error != null ? 'ERROR: ${log.error}\n' : ''}'
        '${log.stackTrace != null ? 'STACKTRACE:\n${log.stackTrace}\n' : ''}'
        '\n'
      ,).join(),);
    
    final logText = buffer.toString();
    Clipboard.setData(ClipboardData(text: logText));
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${logs.length} log entries to clipboard')),
    );
  }
  
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((final _) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  
  List<LogEntry> get _filteredLogs {
    if (_filterText.isEmpty) {
      return Logger.getLogs();
    }
    return Logger.getLogs().where((final log) =>
        log.message.toLowerCase().contains(_filterText.toLowerCase()) ||
        log.level.toLowerCase().contains(_filterText.toLowerCase()),
    ).toList();
  }
  
  Color _getLevelColor(final String level) {
    switch (level.toUpperCase()) {
      case 'DEBUG':
        return Colors.blue;
      case 'INFO':
        return Colors.green;
      case 'WARNING':
        return Colors.orange;
      case 'ERROR':
        return Colors.red;
      case 'CRITICAL':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
  
  @override
  Widget build(final BuildContext context) {
    if (!kDebugMode) {
      return Scaffold(
        appBar: AppBar(title: const Text('Debug Logs')),
        body: const Center(
          child: Text('Debug logs are only available in debug mode'),
        ),
      );
    }
    
    final logs = _filteredLogs;
    final logCount = Logger.getLogCount();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy All Logs',
            onPressed: () => _copyAllLogs(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _refreshLogs,
          ),
          IconButton(
            icon: const Icon(Icons.clear),
            tooltip: 'Clear Logs',
            onPressed: () => _clearLogs(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search logs...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _filterText.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _filterText = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              onChanged: (final value) {
                setState(() => _filterText = value);
              },
            ),
          ),
          
          // Stats bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Text(
                  'Total: $logCount',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                Text(
                  'Filtered: ${logs.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                if (_filterText.isNotEmpty)
                  Chip(
                    label: const Text('Filtered'),
                    avatar: const Icon(Icons.filter_list, size: 16),
                    onDeleted: () {
                      _searchController.clear();
                      setState(() => _filterText = '');
                    },
                  ),
              ],
            ),
          ),
          
          // Logs list
          Expanded(
            child: logs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.article_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          logCount == 0
                              ? 'No logs yet'
                              : 'No logs match your search',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: logs.length,
                    shrinkWrap: false,
                    itemBuilder: (final context, final index) {
                      final log = logs[index];
                      final color = _getLevelColor(log.level);
                      
                      return _LogEntryWidget(
                        log: log,
                        color: color,
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: logs.isNotEmpty
          ? FloatingActionButton(
              mini: true,
              onPressed: _scrollToBottom,
              child: const Icon(Icons.arrow_downward),
            )
          : null,
    );
  }
}

class _LogEntryWidget extends StatelessWidget {
  const _LogEntryWidget({
    required this.log,
    required this.color,
  });
  
  final LogEntry log;
  final Color color;
  
  String _buildFullLogText() {
    var text = '[${log.formattedTime}] [${log.level}]\n';
    text += '${log.message}\n';
    
    if (log.error != null) {
      text += 'ERROR: ${log.error}\n';
    }
    
    if (log.stackTrace != null) {
      text += 'STACKTRACE:\n${log.stackTrace}\n';
    }
    
    return text;
  }
  
  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    final fullLogText = _buildFullLogText();
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.all(12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: color,
            width: 4,
          ),
        ),
      ),
      child: SelectableText(
        fullLogText,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          height: 1.6,
          letterSpacing: 0.3,
          color: _getTextColorForLevel(log.level),
        ),
      ),
    );
  }
  
  Color _getTextColorForLevel(final String level) {
    switch (level.toUpperCase()) {
      case 'DEBUG':
        return const Color(0xFF424242); // Dark gray for good contrast
      case 'INFO':
        return const Color(0xFF2E7D32); // Darker green
      case 'WARNING':
        return const Color(0xFFE65100); // Darker orange
      case 'ERROR':
        return const Color(0xFFC62828); // Dark red
      case 'CRITICAL':
        return const Color(0xFF6A1B9A); // Darker purple
      default:
        return Colors.grey.shade900;
    }
  }
}
