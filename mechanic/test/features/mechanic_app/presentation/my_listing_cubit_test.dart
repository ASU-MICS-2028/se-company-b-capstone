import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/my_listing.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/my_listing_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/my_listing_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRepository extends Mock implements MyListingRepository {}

void main() {
  late _MockRepository repository;
  final savedAt = DateTime.utc(2026, 12, 14, 9);

  setUpAll(() => registerFallbackValue(ReportableAvailability.busy));

  setUp(() {
    repository = _MockRepository();
    when(
      () => repository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
  });

  blocTest<MyListingCubit, MyListingState>(
    'load ticks the option the mechanic last reported (M1)',
    build: () => MyListingCubit(repository),
    act: (cubit) => cubit.load(),
    expect: () => [
      const MyListingState(),
      MyListingState(
        status: MyListingStatus.loaded,
        listing: listing(),
        selected: ReportableAvailability.available,
      ),
    ],
  );

  blocTest<MyListingCubit, MyListingState>(
    'saving a new status updates the listing and marks it just saved (M2)',
    build: () {
      when(
        () => repository.reportAvailability('M12', ReportableAvailability.busy),
      ).thenAnswer((_) async => Success(savedAt));
      return MyListingCubit(repository);
    },
    act: (cubit) async {
      await cubit.load();
      cubit.select(ReportableAvailability.busy);
      await cubit.save();
    },
    skip: 3,
    expect: () => [
      MyListingState(
        status: MyListingStatus.loaded,
        listing: listing(),
        selected: ReportableAvailability.busy,
        saving: true,
      ),
      MyListingState(
        status: MyListingStatus.loaded,
        listing: listing(
          reportedStatus: ReportableAvailability.busy,
          reportedAt: savedAt,
        ),
        selected: ReportableAvailability.busy,
        justSaved: true,
      ),
    ],
  );

  blocTest<MyListingCubit, MyListingState>(
    'a paused listing ignores taps and never saves (M3)',
    build: () {
      when(
        () => repository.getListing(),
      ).thenAnswer((_) async => Success(listing(paused: true)));
      return MyListingCubit(repository);
    },
    act: (cubit) async {
      await cubit.load();
      cubit.select(ReportableAvailability.busy);
      await cubit.save();
    },
    skip: 2,
    expect: () => <MyListingState>[],
    verify: (_) =>
        verifyNever(() => repository.reportAvailability(any(), any())),
  );

  blocTest<MyListingCubit, MyListingState>(
    'a listing paused since it loaded reloads to show M3',
    build: () {
      var calls = 0;
      when(() => repository.getListing()).thenAnswer(
        (_) async =>
            Success(listing(paused: calls++ > 0, pausedReason: 'Complaint')),
      );
      when(() => repository.reportAvailability(any(), any())).thenAnswer(
        (_) async => const Err(
          ServerFailure('paused', code: 'listing_paused', statusCode: 409),
        ),
      );
      return MyListingCubit(repository);
    },
    act: (cubit) async {
      await cubit.load();
      await cubit.save();
    },
    verify: (cubit) {
      expect(cubit.state.listing!.paused, isTrue);
      expect(cubit.state.saveFailure, isNull);
    },
  );

  blocTest<MyListingCubit, MyListingState>(
    'any other save failure is kept to show, and the choice stays',
    build: () {
      when(
        () => repository.reportAvailability(any(), any()),
      ).thenAnswer((_) async => const Err(NetworkFailure()));
      return MyListingCubit(repository);
    },
    act: (cubit) async {
      await cubit.load();
      cubit.select(ReportableAvailability.unavailable);
      await cubit.save();
    },
    verify: (cubit) {
      expect(cubit.state.saveFailure, const NetworkFailure());
      expect(cubit.state.selected, ReportableAvailability.unavailable);
      expect(cubit.state.saving, isFalse);
      expect(cubit.state.justSaved, isFalse);
    },
  );
}
