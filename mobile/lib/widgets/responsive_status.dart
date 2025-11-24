// Responsive Status component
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

import 'package:flutter/material.dart';

/// A responsive status indicator widget that displays online/offline
/// status with adaptive sizing.
///
/// This widget automatically adjusts its size based on available space
/// and can be configured for compact display.
class ResponsiveStatus extends StatelessWidget {
  /// Creates a ResponsiveStatus widget with the specified parameters.
  const ResponsiveStatus({
    super.key,
    required this.isOnline,
    required this.status,
    this.margin = const EdgeInsets.only(right: 8),
    this.compact = false,
  });

  /// Whether the device is currently online.
  final bool isOnline;
  
  /// The status text to display.
  final String status;
  
  /// The margin around the widget.
  final EdgeInsets margin;
  
  /// Whether to use compact sizing regardless of available space.
  final bool compact;

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return LayoutBuilder(
      // ignore: prefer_expression_function_bodies
      builder: (final context, final constraints) {
        // Calculate sizes based on available width or compact override
        final maxWidth = constraints.maxWidth;
        final iconSize = compact ? 12.0 : (maxWidth * 0.04).clamp(16.0, 24.0);
        final fontSize = compact ? 9.0 : (maxWidth * 0.03).clamp(12.0, 16.0);
        final padding = compact
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3)
            : EdgeInsets.symmetric(
                vertical: (maxWidth * 0.02).clamp(6.0, 12.0),
                horizontal: (maxWidth * 0.03).clamp(8.0, 16.0),
              );

        // Determine colors and icon based on status
        Color backgroundColor;
        IconData iconData;
        
        if (!isOnline) {
          backgroundColor = Colors.grey;
          iconData = Icons.wifi_off;
        } else if (status.contains('Not signed in')) {
          backgroundColor = Colors.orange;
          iconData = Icons.person_off;
        } else if (status.contains('pending')) {
          backgroundColor = Colors.orange;
          iconData = Icons.sync_problem;
        } else if (status.contains('Syncing')) {
          backgroundColor = Colors.blue;
          iconData = Icons.sync;
        } else if (status.contains('Synced')) {
          backgroundColor = Colors.green;
          iconData = Icons.cloud_done;
        } else if (status.contains('failed')) {
          backgroundColor = Colors.red;
          iconData = Icons.error;
        } else {
          backgroundColor = Theme.of(context).primaryColor;
          iconData = Icons.wifi;
        }

        return Container(
          padding: padding,
          margin: margin,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(compact ? 12 : iconSize),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                iconData,
                color: Colors.white,
                size: iconSize,
              ),
              SizedBox(width: iconSize * 0.25),
              Text(
                status,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
