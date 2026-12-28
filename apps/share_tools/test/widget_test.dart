import 'package:flutter_test/flutter_test.dart';
import 'package:share_tools/main.dart';
import 'package:share_tools_core/share_tools_core.dart';

void main() {
  testWidgets('Shows setup instructions when Supabase is not configured',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ShareToolsUnconfiguredApp());

    expect(find.text('Connect Supabase to launch ShareTools'), findsOneWidget);
    expect(find.text('Run the database schema'), findsOneWidget);
    expect(find.text('Add your project keys to .env'), findsOneWidget);
  });

  test('UserProfile computes initials properly', () {
    const twoWords = UserProfile(
      id: '1',
      fullName: 'Maya Patel',
      neighborhood: 'Maple Heights',
      neighborhoodNormalized: 'maple heights',
    );
    const singleWord = UserProfile(
      id: '2',
      fullName: 'Sam',
      neighborhood: 'Maple Heights',
      neighborhoodNormalized: 'maple heights',
    );

    expect(twoWords.initials, 'MP');
    expect(singleWord.initials, 'S');
  });

  test('BorrowRequest overdue flag respects status and due date', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 2));
    final tomorrow = DateTime.now().add(const Duration(days: 2));

    final overdueLoan = BorrowRequest(
      id: 'r1',
      toolId: 't1',
      borrowerId: 'u2',
      ownerId: 'u1',
      requestedDays: 3,
      status: BorrowStatus.approved,
      createdAt: yesterday,
      dueDate: yesterday,
    );
    final activeLoan = BorrowRequest(
      id: 'r2',
      toolId: 't1',
      borrowerId: 'u2',
      ownerId: 'u1',
      requestedDays: 3,
      status: BorrowStatus.approved,
      createdAt: DateTime.now(),
      dueDate: tomorrow,
    );
    final returnedLoan = BorrowRequest(
      id: 'r3',
      toolId: 't1',
      borrowerId: 'u2',
      ownerId: 'u1',
      requestedDays: 3,
      status: BorrowStatus.returned,
      createdAt: yesterday,
      dueDate: yesterday,
    );

    expect(overdueLoan.isOverdue, isTrue);
    expect(activeLoan.isOverdue, isFalse);
    expect(returnedLoan.isOverdue, isFalse);
  });

  test('DateFormatters.relativeDue formats overdue, today, and future days', () {
    final now = DateTime.now();
    expect(DateFormatters.relativeDue(now), 'Due today');
    expect(
      DateFormatters.relativeDue(now.add(const Duration(days: 1))),
      'Due tomorrow',
    );
    expect(
      DateFormatters.relativeDue(now.add(const Duration(days: 4))),
      'Due in 4 days',
    );
    expect(
      DateFormatters.relativeDue(now.subtract(const Duration(days: 1))),
      'Overdue by 1 day',
    );
  });
}
