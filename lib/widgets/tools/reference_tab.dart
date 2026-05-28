import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_theme.dart';
import 'tools_shared_widgets.dart';
import '../../models/tools_models.dart';

class ReferenceTab extends StatelessWidget {
  final bool isDark;

  const ReferenceTab({super.key, required this.isDark});


  static const _osiLayers = [
    OsiLayer('7', 'Application',  'HTTP, FTP, SMTP, DNS',         AppTheme.accent),
    OsiLayer('6', 'Presentation', 'SSL, TLS, JPEG, ASCII',        Color(0xFF06B6D4)),
    OsiLayer('5', 'Session',      'NetBIOS, RPC, SQL',            Color(0xFF3B82F6)),
    OsiLayer('4', 'Transport',    'TCP, UDP, Port Numbers',        AppTheme.accentSecondary),
    OsiLayer('3', 'Network',      'IP, ICMP, ARP, Router',        Color(0xFF8B5CF6)),
    OsiLayer('2', 'Data Link',    'Ethernet, MAC, Switch',        Color(0xFFEC4899)),
    OsiLayer('1', 'Physical',     'Cable, Fiber, Signal, Hub',    AppTheme.warning),
  ];

  static const _ports = [
    PortItem('20/21', 'FTP',   'File Transfer Protocol',    'TCP',     AppTheme.accent),
    PortItem('22',    'SSH',   'Secure Shell',              'TCP',     AppTheme.success),
    PortItem('23',    'Telnet','Remote Terminal',           'TCP',     AppTheme.warning),
    PortItem('25',    'SMTP',  'Simple Mail Transfer',      'TCP',     Color(0xFF06B6D4)),
    PortItem('53',    'DNS',   'Domain Name System',        'TCP/UDP', AppTheme.accentSecondary),
    PortItem('67/68', 'DHCP',  'Dynamic Host Config',       'UDP',     Colors.orange),
    PortItem('80',    'HTTP',  'HyperText Transfer',        'TCP',     Color(0xFF3B82F6)),
    PortItem('110',   'POP3',  'Post Office Protocol v3',   'TCP',     Color(0xFFEC4899)),
    PortItem('143',   'IMAP',  'Internet Message Access',   'TCP',     AppTheme.accent),
    PortItem('443',   'HTTPS', 'HTTP Secure (TLS/SSL)',     'TCP',     AppTheme.success),
    PortItem('3389',  'RDP',   'Remote Desktop Protocol',   'TCP',     AppTheme.warning),
  ];

  static const _ranges = [
    RangeItem('10.0.0.0/8',      '10.0.0.0 – 10.255.255.255',        '16,777,216', 'Class A'),
    RangeItem('172.16.0.0/12',   '172.16.0.0 – 172.31.255.255',      '1,048,576',  'Class B'),
    RangeItem('192.168.0.0/16',  '192.168.0.0 – 192.168.255.255',    '65,536',     'Class C'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _OsiSection(layers: _osiLayers, isDark: isDark),
        const SizedBox(height: 20),
        _PortsSection(ports: _ports, isDark: isDark),
        const SizedBox(height: 20),
        _PrivateRangesSection(ranges: _ranges, isDark: isDark),
      ],
    );
  }
}


class _OsiSection extends StatelessWidget {
  final List<OsiLayer> layers;
  final bool isDark;

  const _OsiSection({required this.layers, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SectionTitle(
          title: 'مدل OSI',
          icon: Icons.layers_outlined,
          color: AppTheme.accent,
          isDark: isDark,
        ),
        ...layers.asMap().entries.map((e) {
          final layer = e.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: layer.color.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    layer.protocols,
                    style: GoogleFonts.orbitron(
                      fontSize: 10,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(layer.name,
                        style: GoogleFonts.orbitron(
                            fontSize: 12, fontWeight: FontWeight.w700, color: layer.color)),
                    Text('Layer ${layer.number}',
                        style: GoogleFonts.orbitron(
                            fontSize: 9, color: layer.color.withOpacity(0.6))),
                  ],
                ),
                const SizedBox(width: 10),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: layer.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(layer.number,
                        style: GoogleFonts.orbitron(
                            fontSize: 14, fontWeight: FontWeight.w900, color: layer.color)),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 50 * e.key));
        }),
      ],
    );
  }
}


class _PortsSection extends StatelessWidget {
  final List<PortItem> ports;
  final bool isDark;

  const _PortsSection({required this.ports, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SectionTitle(
          title: 'پورت‌های متداول',
          icon: Icons.settings_ethernet_outlined,
          color: AppTheme.accentSecondary,
          isDark: isDark,
        ),
        ...ports.asMap().entries.map((e) {
          final port = e.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: port.color.withOpacity(0.15)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.black.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(port.transport,
                      style: GoogleFonts.orbitron(
                        fontSize: 9,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                        fontWeight: FontWeight.w600,
                      )),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(port.description,
                      style: GoogleFonts.vazirmatn(
                        fontSize: 11,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                      )),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(port.name,
                        style: GoogleFonts.orbitron(
                            fontSize: 12, fontWeight: FontWeight.w700, color: port.color)),
                    Text('Port ${port.port}',
                        style: GoogleFonts.orbitron(
                            fontSize: 9, color: port.color.withOpacity(0.6))),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 40 * e.key));
        }),
      ],
    );
  }
}


class _PrivateRangesSection extends StatelessWidget {
  final List<RangeItem> ranges;
  final bool isDark;

  const _PrivateRangesSection({required this.ranges, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SectionTitle(
          title: 'آدرس‌های Private (RFC 1918)',
          icon: Icons.lock_outline_rounded,
          color: AppTheme.success,
          isDark: isDark,
        ),
        ...ranges.map((r) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.success.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(r.cls,
                            style: GoogleFonts.orbitron(
                                fontSize: 10,
                                color: AppTheme.success,
                                fontWeight: FontWeight.w700)),
                      ),
                      Text(r.cidr,
                          style: GoogleFonts.orbitron(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.success)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(r.range,
                      style: GoogleFonts.orbitron(
                        fontSize: 11,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                      ),
                      textAlign: TextAlign.right),
                  const SizedBox(height: 2),
                  Text('${r.hosts} هاست',
                      style: GoogleFonts.vazirmatn(
                          fontSize: 11, color: AppTheme.success.withOpacity(0.8)),
                      textDirection: TextDirection.rtl),
                ],
              ),
            )),
      ],
    );
  }
}
