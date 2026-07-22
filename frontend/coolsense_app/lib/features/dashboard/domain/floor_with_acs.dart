import '../../floors/domain/ac.dart';
import '../../floors/domain/floor.dart';

class FloorWithAcs {
  const FloorWithAcs({required this.floor, required this.acs});

  final Floor floor;
  final List<Ac> acs;
}