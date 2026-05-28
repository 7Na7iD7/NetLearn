import 'package:flutter/material.dart';

class ResultItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const ResultItem(this.label, this.value, this.icon, this.color);
}


class ConvResult {
  final String base;
  final String value;
  final IconData icon;
  final Color color;

  const ConvResult(this.base, this.value, this.icon, this.color);
}


class OsiLayer {
  final String number;
  final String name;
  final String protocols;
  final Color color;

  const OsiLayer(this.number, this.name, this.protocols, this.color);
}

class PortItem {
  final String port;
  final String name;
  final String description;
  final String transport;
  final Color color;

  const PortItem(this.port, this.name, this.description, this.transport, this.color);
}

class RangeItem {
  final String cidr;
  final String range;
  final String hosts;
  final String cls;

  const RangeItem(this.cidr, this.range, this.hosts, this.cls);
}
