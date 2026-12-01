import 'package:flutter/material.dart';
import 'package:statera/data/enums/enums.dart';
import 'package:statera/utils/utils.dart';

class DebtIndicator extends StatelessWidget {
  final double debt;
  final DebtDirection debtDirection;

  const DebtIndicator({
    super.key,
    required this.debt,
    required this.debtDirection,
  });

  const DebtIndicator.outward({Key? key, required double debt})
    : this(key: key, debt: debt, debtDirection: DebtDirection.outward);

  const DebtIndicator.inward({Key? key, required double debt})
    : this(key: key, debt: debt, debtDirection: DebtDirection.inward);

  @override
  Widget build(BuildContext context) {
    final isOutward = debtDirection == DebtDirection.outward;

    return Visibility(
      visible: !approxEqual(debt, 0),
      child: Row(
        children: [
          Text(debt.toStringAsFixed(2)),
          Icon(
            isOutward
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            color: isOutward ? Colors.red[400] : Colors.green[400],
          ),
        ],
      ),
    );
  }
}
