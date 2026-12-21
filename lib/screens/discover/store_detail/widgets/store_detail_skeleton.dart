import 'package:crdts/main_widgets/themes/themes.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/material.dart';

class StoreDetailSkeleton extends StatelessWidget {
  const StoreDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width - 40;
    return Skeleton(child: SkeletonBox(width: w, height: w * 0.55, radius: 16));
  }
}
