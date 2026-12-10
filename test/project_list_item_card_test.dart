import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rawnaq/features/projects/domain/entities/project_entity.dart';
import 'package:rawnaq/features/projects/domain/enums/project_status.dart';
import 'package:rawnaq/features/projects/domain/enums/project_type.dart';
import 'package:rawnaq/features/projects/presentation/widgets/project_list_item_card.dart';

void main() {
  for (final type in [ProjectType.execution, ProjectType.design]) {
    testWidgets(
      '${type.name} card gates schedule and displays optional nickname',
      (tester) async {
        Future<void> pumpCard(
          ProjectStatus status, {
          String? nickname,
          bool hasStartDate = true,
        }) {
          return tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 300,
                    height: 176,
                    child: ProjectListItemCard(
                      project: ProjectEntity(
                        id: 'project',
                        name: 'مشروع تجريبي',
                        clientName: 'اسم العميل',
                        clientNickname: nickname,
                        startDate: DateTime(2026, 1, 1),
                        endDate: DateTime(2026, 12, 31),
                        hasStartDate: hasStartDate,
                        status: status,
                        type: type,
                        progress: 0,
                        totalPrice: 100,
                      ),
                      compact: true,
                      enableNavigation: false,
                      showArchiveActions: false,
                      showRestoreActions: false,
                      showStatusActions: false,
                      onNavigate: (_) {},
                      onEdit: (_) {},
                      onArchive: null,
                      onDelete: null,
                      onRestore: null,
                      onMoveToExecution: null,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final durationText = find.textContaining('يوم');
        const nickname = 'أم علي';
        await pumpCard(ProjectStatus.pendingSignature, nickname: nickname);
        expect(find.text(nickname), findsOneWidget);
        expect(
          tester.getTopLeft(find.text(nickname)).dy,
          greaterThan(tester.getTopLeft(find.text('اسم العميل')).dy),
        );
        expect(durationText, findsNothing);

        await pumpCard(ProjectStatus.execution, nickname: nickname);
        expect(durationText, findsOneWidget);
        expect(tester.takeException(), isNull);

        await pumpCard(ProjectStatus.execution, hasStartDate: false);
        expect(find.text(nickname), findsNothing);
        expect(durationText, findsNothing);
      },
    );
  }
}
