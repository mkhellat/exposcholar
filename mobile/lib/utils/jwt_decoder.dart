// Jwt Decoder component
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

// Utility functions for decoding JWT tokens without external dependencies.
// 
// This module provides lightweight JWT decoding to extract token information
// such as expiration time without requiring additional packages.

import 'dart:convert';

/// Decodes a JWT token and returns the payload as a map.
/// 
/// Returns null if the token is invalid or cannot be decoded.
/// This function only decodes the token - 
/// it does NOT verify the signature. Use a proper JWT
/// library for signature verification.
/// 
/// **Parameters:**
/// - [token]: The JWT token string to decode
/// 
/// **Returns:** The decoded payload as a `Map<String, dynamic>`, or null if 
/// invalid
Map<String, dynamic>? decodeJWT(final String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) {
      return null;
    }

    // Decode the payload (second part of JWT)
    final payload = parts[1];
    
    // Normalize base64 (handle URL-safe and standard base64)
    String normalized = payload.replaceAll('-', '+').replaceAll('_', '/');
    
    // Add padding if needed
    switch (normalized.length % 4) {
      case 1:
        normalized += '===';  // Need 3 paddings
        break;
      case 2:
        normalized += '==';   // Need 2 paddings
        break;
      case 3:
        normalized += '=';     // Need 1 padding
        break;
    }
    
    final decoded = utf8.decode(base64.decode(normalized));
    return json.decode(decoded) as Map<String, dynamic>;
  } catch (e) {
    // Silently fail - token might be invalid format
    return null;
  }
}

/// Gets the expiration time from a JWT token.
/// 
/// Returns the expiration DateTime if present in the token, null otherwise.
/// 
/// **Parameters:**
/// - [token]: The JWT token string
/// 
/// **Returns:** The expiration DateTime, or null if not found or invalid
DateTime? getTokenExpiration(final String token) {
  final payload = decodeJWT(token);
  if (payload == null) return null;
  
  final exp = payload['exp'] as int?;
  if (exp == null) return null;
  
  // JWT exp is in seconds since epoch, convert to milliseconds
  return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
}

/// Calculates the time remaining until token expiration.
/// 
/// Returns a Duration representing the time remaining, or null if
/// the token is invalid or doesn't have an expiration claim.
/// 
/// **Parameters:**
/// - [token]: The JWT token string
/// 
/// **Returns:** Duration until expiration, or null if invalid/expired
Duration? getTokenTimeRemaining(final String token) {
  final expiration = getTokenExpiration(token);
  if (expiration == null) return null;
  
  final now = DateTime.now();
  final remaining = expiration.difference(now);
  
  // Return Duration.zero if already expired
  return remaining.isNegative ? Duration.zero : remaining;
}

/// Checks if a token will expire within a specified time window.
/// 
/// **Parameters:**
/// - [token]: The JWT token string
/// - [minutes]: The number of minutes before expiration to consider "soon" 
///   (default: 30)
/// 
/// **Returns:** True if token expires within the specified window, false 
/// otherwise
bool isTokenExpiringSoon(final String token, {final int minutes = 30}) {
  final remaining = getTokenTimeRemaining(token);
  if (remaining == null) return false;
  
  return remaining.inMinutes < minutes;
}

/// Default threshold for warning about token expiration (in minutes).
const int defaultTokenExpirationWarningMinutes = 30;
