// Logger component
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

import 'dart:collection';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Production-ready logging utility for ExpoScholar
/// 
/// This logger provides different log levels and automatically
/// handles debug vs production environments.
class Logger {
  static const String _tag = 'ExpoScholar';
  
  /// In-memory log storage for debug screen (max 1000 entries)
  static final ListQueue<LogEntry> _logEntries = ListQueue<LogEntry>(1000);
  
  /// Log debug information (only in debug mode)
  static void debug(
    final String message,
    [final Object? error, final StackTrace? stackTrace,]
  ) {
    _addToMemory('DEBUG', message, error, stackTrace);
    if (kDebugMode) {
      // Use both print() and developer.log() for maximum visibility in debug
      print('$_tag: $message');
      developer.log(
        message,
        name: _tag,
        level: 800, // Debug level
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
  
  /// Log informational messages
  static void info(
    final String message,
    [final Object? error, final StackTrace? stackTrace,]
  ) {
    _addToMemory('INFO', message, error, stackTrace);
    if (kDebugMode) {
      print('$_tag INFO: $message');
    }
    developer.log(
      message,
      name: _tag,
      level: 700, // Info level
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Log warnings
  static void warning(
    final String message,
    [final Object? error, final StackTrace? stackTrace,]
  ) {
    _addToMemory('WARNING', message, error, stackTrace);
    if (kDebugMode) {
      print('$_tag WARNING: $message');
    }
    developer.log(
      message,
      name: _tag,
      level: 900, // Warning level
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Log errors
  static void error(
    final String message,
    [final Object? error, final StackTrace? stackTrace,]
  ) {
    _addToMemory('ERROR', message, error, stackTrace);
    if (kDebugMode) {
      print('$_tag ERROR: $message');
    }
    developer.log(
      message,
      name: _tag,
      level: 1000, // Error level
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Log critical errors
  static void critical(
    final String message,
    [final Object? error, final StackTrace? stackTrace,]
  ) {
    _addToMemory('CRITICAL', message, error, stackTrace);
    if (kDebugMode) {
      print('$_tag CRITICAL: $message');
    }
    developer.log(
      message,
      name: _tag,
      level: 1200, // Critical level
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Add log entry to in-memory storage
  static void _addToMemory(
    final String level,
    final String message,
    final Object? error,
    final StackTrace? stackTrace,
  ) {
    if (kDebugMode) {
      final entry = LogEntry(
        timestamp: DateTime.now(),
        level: level,
        message: message,
        error: error?.toString(),
        stackTrace: stackTrace?.toString(),
      );
      _logEntries.add(entry);
    }
  }
  
  /// Get all log entries
  static List<LogEntry> getLogs() => _logEntries.toList();
  
  /// Clear all log entries
  static void clearLogs() {
    _logEntries.clear();
  }
  
  /// Get log count
  static int getLogCount() => _logEntries.length;
}

/// Represents a single log entry for debugging purposes.
class LogEntry {
  /// Creates a new [LogEntry] with the given details.
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.error,
    this.stackTrace,
  });
  
  /// When this log entry was created.
  final DateTime timestamp;
  
  /// The severity level of the log entry (DEBUG, INFO, WARNING, ERROR,
  /// CRITICAL).
  final String level;
  
  /// The main log message.
  final String message;
  
  /// Optional error details, if any.
  final String? error;
  
  /// Optional stack trace, if any.
  final String? stackTrace;
  
  /// Returns a formatted time string (HH:MM:SS.M).
  String get formattedTime {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final second = timestamp.second.toString().padLeft(2, '0');
    final millisecond = (timestamp.millisecond ~/ 100).toString();
    return '$hour:$minute:$second.$millisecond';
  }
}
