import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

bool isCloudImage(String location) =>
    location.startsWith('http://') || location.startsWith('https://');

/// The photo of a scan: a file on this phone, or a web address for older
/// scans that were saved to Firebase.
ImageProvider scanImageProvider(String location) => isCloudImage(location)
    ? CachedNetworkImageProvider(location)
    : FileImage(File(location)) as ImageProvider;
