// import 'package:flutter/material.dart';
// import 'package:granite/src/editable/editable_paragraph.dart';
// import 'package:granite/src/editable/editable_widget.dart';

// class TableProps {
//   const TableProps({
//     required this.rows,
//     required this.columns,
//   });

//   final int rows;
//   final int columns;

//   TableProps copyWith({
//     int? rows,
//     int? columns,
//   }) {
//     return TableProps(
//       rows: rows ?? this.rows,
//       columns: columns ?? this.columns,
//     );
//   }
// }

// class EditableTable extends EditableWidget<TableProps> {
//   const EditableTable({
//     required super.key,
//     required super.initialData,
//   });

//   @override
//   State<StatefulWidget> createState() => EditableTableState();
// }

// class EditableTableState extends EditableWidgetState<TableProps> {
//   @override
//   Widget buildEditable(BuildContext context) {
//     return Table(
//       border: TableBorder.all(
//         color: Colors.white,
//       ),
//       children: List.generate(data.rows + 1, (row) {
//         if (row == data.rows) {
//           return TableRow(
//             children: List.generate(data.columns + 1, (column) {
//               if (column == data.columns) {
//                 return const SizedBox.shrink();
//               }

//               return IconButton(
//                 icon: const Icon(Icons.add),
//                 onPressed: () {
//                   data = data.copyWith(rows: data.rows + 1);
//                 },
//                 padding: EdgeInsets.zero,
//               );
//             }),
//           );
//         }

//         return TableRow(
//           children: List.generate(data.columns + 1, (column) {
//             if (column == data.columns) {
//               return IconButton(
//                 icon: const Icon(Icons.add),
//                 padding: EdgeInsets.zero,
//                 onPressed: () {
//                   data = data.copyWith(columns: data.columns + 1);
//                 },
//               );
//             }

//             return EditableParagraph();
//           }),
//         );
//       }),
//     );
//   }
// }
