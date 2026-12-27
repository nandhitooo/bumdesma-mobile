import 'package:equatable/equatable.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => const [];
}

class SettingsLoadIfNeeded extends SettingsEvent {
  const SettingsLoadIfNeeded();
}

class SettingsRefreshRequested extends SettingsEvent {
  const SettingsRefreshRequested();
}
