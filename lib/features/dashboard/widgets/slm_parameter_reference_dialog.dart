import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Representation of a single SLM parameter specification row.
class SlmParamSpec {
  final String key;
  final String desktopLabel;
  final String mobileLabel;
  final String webxiOutput;
  final String category;
  final String timeBasis; // e.g., 'τ = 125 ms (Cadence: 250 ms)'
  final String definition;
  final String idleLiveBehavior;
  final String measuringBehavior;
  final bool isExperimental;

  const SlmParamSpec({
    required this.key,
    required this.desktopLabel,
    required this.mobileLabel,
    required this.webxiOutput,
    required this.category,
    required this.timeBasis,
    required this.definition,
    required this.idleLiveBehavior,
    required this.measuringBehavior,
    this.isExperimental = false,
  });
}

/// Comprehensive master catalog of HBK 2255 / B&K 2245 sound level meter parameters.
const List<SlmParamSpec> kMasterSlmParameterSpecs = [
  // 1. Instantaneous Fast Levels (tau = 125 ms, 250 ms cadence)
  SlmParamSpec(
    key: 'LAF (250ms)',
    desktopLabel: 'Fast LAF Level (250ms)',
    mobileLabel: 'Fast LAF (250ms)',
    webxiOutput: 'LAF (Seq 100/101)',
    category: 'Instantaneous Fast',
    timeBasis: 'τ = 125 ms (Cadence: 250 ms)',
    definition: 'Fast time-weighted sound level with A-frequency weighting filter per IEC 61672-1.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LCF (250ms)',
    desktopLabel: 'Fast LCF Level (250ms)',
    mobileLabel: 'Fast LCF (250ms)',
    webxiOutput: 'LCF (Seq 101/102)',
    category: 'Instantaneous Fast',
    timeBasis: 'τ = 125 ms (Cadence: 250 ms)',
    definition: 'Fast time-weighted sound level with C-frequency weighting filter per IEC 61672-1.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LZF (250ms)',
    desktopLabel: 'Fast LZF Level (250ms)',
    mobileLabel: 'Fast LZF (250ms)',
    webxiOutput: 'LZF (Seq 101/103)',
    category: 'Instantaneous Fast',
    timeBasis: 'τ = 125 ms (Cadence: 250 ms)',
    definition: 'Fast time-weighted sound level with unweighted Flat Z-filter per IEC 61672-1.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),

  // 2. Instantaneous Slow Levels (tau = 1000 ms, 250 ms cadence)
  SlmParamSpec(
    key: 'LAS (250ms)',
    desktopLabel: 'Slow LAS Level (250ms)',
    mobileLabel: 'Slow LAS (250ms)',
    webxiOutput: 'LAS (Seq 101/104)',
    category: 'Instantaneous Slow',
    timeBasis: 'τ = 1000 ms (Cadence: 250 ms)',
    definition: 'Slow time-weighted sound level (1s exponential detector) with A-weighting.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LCS (250ms)',
    desktopLabel: 'Slow LCS Level (250ms)',
    mobileLabel: 'Slow LCS (250ms)',
    webxiOutput: 'LCS (Seq 101/105)',
    category: 'Instantaneous Slow',
    timeBasis: 'τ = 1000 ms (Cadence: 250 ms)',
    definition: 'Slow time-weighted sound level (1s exponential detector) with C-weighting.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LZS (250ms)',
    desktopLabel: 'Slow LZS Level (250ms)',
    mobileLabel: 'Slow LZS (250ms)',
    webxiOutput: 'LZS (Seq 101/106)',
    category: 'Instantaneous Slow',
    timeBasis: 'τ = 1000 ms (Cadence: 250 ms)',
    definition: 'Slow time-weighted sound level (1s exponential detector) with Flat Z-weighting.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),

  // 3. Instantaneous Impulse Levels (tau_rise = 35 ms, tau_fall = 1500 ms)
  SlmParamSpec(
    key: 'LAI (250ms)',
    desktopLabel: 'Impulse LAI Level (250ms)',
    mobileLabel: 'Impulse LAI (250ms)',
    webxiOutput: 'LAI (Seq 101/107)',
    category: 'Instantaneous Impulse',
    timeBasis: 'τ = 35 ms / 1500 ms (Cadence: 250 ms)',
    definition: 'Impulse-weighted sound level (35 ms rise, 1500 ms decay detector) with A-weighting.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LCI (250ms)',
    desktopLabel: 'Impulse LCI Level (250ms)',
    mobileLabel: 'Impulse LCI (250ms)',
    webxiOutput: 'LCI (Seq 101/108)',
    category: 'Instantaneous Impulse',
    timeBasis: 'τ = 35 ms / 1500 ms (Cadence: 250 ms)',
    definition: 'Impulse-weighted sound level with C-weighting per IEC 61672-1.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),
  SlmParamSpec(
    key: 'LZI (250ms)',
    desktopLabel: 'Impulse LZI Level (250ms)',
    mobileLabel: 'Impulse LZI (250ms)',
    webxiOutput: 'LZI (Seq 101/109)',
    category: 'Instantaneous Impulse',
    timeBasis: 'τ = 35 ms / 1500 ms (Cadence: 250 ms)',
    definition: 'Impulse-weighted sound level with Flat Z-weighting per IEC 61672-1.',
    idleLiveBehavior: 'Active live stream (~4 Hz)',
    measuringBehavior: 'Active live stream (~4 Hz)',
  ),

  // 4. Short-Term Integrating Leq (T = 1s)
  SlmParamSpec(
    key: 'LAeq (1s)',
    desktopLabel: '1-Second Live LAFeq',
    mobileLabel: '1s LAFeq',
    webxiOutput: 'LAeq (Seq 101/110)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Linear Integration T = 1.0 s',
    definition: 'True energy-equivalent continuous sound level integrated over the rolling 1-second sub-interval.',
    idleLiveBehavior: 'Active 1-second rolling Leq',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LCeq (1s)',
    desktopLabel: '1-Second Live LCFeq',
    mobileLabel: '1s LCFeq',
    webxiOutput: 'LCeq (Seq 101/111)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Linear Integration T = 1.0 s',
    definition: 'C-weighted energy-equivalent sound level integrated over the rolling 1-second sub-interval.',
    idleLiveBehavior: 'Active 1-second rolling Leq',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LZeq (1s)',
    desktopLabel: '1-Second Live LZFeq',
    mobileLabel: '1s LZFeq',
    webxiOutput: 'LZeq (Seq 101/112)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Linear Integration T = 1.0 s',
    definition: 'Flat Z-weighted energy-equivalent sound level integrated over the rolling 1-second sub-interval.',
    idleLiveBehavior: 'Active 1-second rolling Leq',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LASeq (1s)',
    desktopLabel: '1-Second Live LASeq',
    mobileLabel: '1s LASeq',
    webxiOutput: 'LASeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Slow Detector Leq T = 1.0 s',
    definition: 'Slow-integrating 1-second equivalent sound level with A-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LCSeq (1s)',
    desktopLabel: '1-Second Live LCSeq',
    mobileLabel: '1s LCSeq',
    webxiOutput: 'LCSeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Slow Detector Leq T = 1.0 s',
    definition: 'Slow-integrating 1-second equivalent sound level with C-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LZSeq (1s)',
    desktopLabel: '1-Second Live LZSeq',
    mobileLabel: '1s LZSeq',
    webxiOutput: 'LZSeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Slow Detector Leq T = 1.0 s',
    definition: 'Slow-integrating 1-second equivalent sound level with Flat Z-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LAIeq (1s)',
    desktopLabel: '1-Second Live LAIeq',
    mobileLabel: '1s LAIeq',
    webxiOutput: 'LAIeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Impulse Detector Leq T = 1.0 s',
    definition: 'Impulse-integrating 1-second equivalent sound level with A-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LCIeq (1s)',
    desktopLabel: '1-Second Live LCIeq',
    mobileLabel: '1s LCIeq',
    webxiOutput: 'LCIeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Impulse Detector Leq T = 1.0 s',
    definition: 'Impulse-integrating 1-second equivalent sound level with C-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),
  SlmParamSpec(
    key: 'LZIeq (1s)',
    desktopLabel: '1-Second Live LZIeq',
    mobileLabel: '1s LZIeq',
    webxiOutput: 'LZIeq,1s (Optional)',
    category: 'Integrating Leq (1s)',
    timeBasis: 'Impulse Detector Leq T = 1.0 s',
    definition: 'Impulse-integrating 1-second equivalent sound level with Flat Z-weighting.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Active 1-second logged interval Leq',
  ),

  // 5. Cumulative Integrating Leq (Total / Measurement Duration)
  SlmParamSpec(
    key: 'LAeq (Total)',
    desktopLabel: 'Total (Cumulative) LAFeq',
    mobileLabel: 'Total LAFeq',
    webxiOutput: 'LAeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Linear Integration T = Measurement Run',
    definition: 'Total cumulative energy-equivalent sound level over the entire elapsed measurement duration.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LCeq (Total)',
    desktopLabel: 'Total (Cumulative) LCFeq',
    mobileLabel: 'Total LCFeq',
    webxiOutput: 'LCeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Linear Integration T = Measurement Run',
    definition: 'Total cumulative C-weighted energy-equivalent sound level over the entire measurement duration.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LZeq (Total)',
    desktopLabel: 'Total (Cumulative) LZFeq',
    mobileLabel: 'Total LZFeq',
    webxiOutput: 'LZeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Linear Integration T = Measurement Run',
    definition: 'Total cumulative Flat Z-weighted energy-equivalent sound level over the entire measurement duration.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LASeq (Total)',
    desktopLabel: 'Total (Cumulative) LASeq',
    mobileLabel: 'Total LASeq',
    webxiOutput: 'LASeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Slow Linear Integration T = Measurement Run',
    definition: 'Total cumulative Slow-weighted energy-equivalent sound level with A-weighting.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LCSeq (Total)',
    desktopLabel: 'Total (Cumulative) LCSeq',
    mobileLabel: 'Total LCSeq',
    webxiOutput: 'LCSeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Slow Linear Integration T = Measurement Run',
    definition: 'Total cumulative Slow-weighted energy-equivalent sound level with C-weighting.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LZSeq (Total)',
    desktopLabel: 'Total (Cumulative) LZSeq',
    mobileLabel: 'Total LZSeq',
    webxiOutput: 'LZSeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Slow Linear Integration T = Measurement Run',
    definition: 'Total cumulative Slow-weighted energy-equivalent sound level with Flat Z-weighting.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LAIeq (Total)',
    desktopLabel: 'Total (Cumulative) LAIeq',
    mobileLabel: 'Total LAIeq',
    webxiOutput: 'LAIeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Impulse Energy Integration T = Meas',
    definition: 'Cumulative equivalent sound level evaluated with impulse detector dynamics over the whole run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LCIeq (Total)',
    desktopLabel: 'Total (Cumulative) LCIeq',
    mobileLabel: 'Total LCIeq',
    webxiOutput: 'LCIeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Impulse Energy Integration T = Meas',
    definition: 'Cumulative equivalent sound level evaluated with impulse detector dynamics and C-weighting.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),
  SlmParamSpec(
    key: 'LZIeq (Total)',
    desktopLabel: 'Total (Cumulative) LZIeq',
    mobileLabel: 'Total LZIeq',
    webxiOutput: 'LZIeq (Total) / Meas',
    category: 'Cumulative Leq',
    timeBasis: 'Impulse Energy Integration T = Meas',
    definition: 'Cumulative equivalent sound level evaluated with impulse detector dynamics and Flat Z-weighting.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Continuously integrating cumulative Leq',
  ),

  // 6. Peak Sound Pressure Levels (True Peak < 50 µs)
  SlmParamSpec(
    key: 'LCpeak (1s)',
    desktopLabel: '1-Second Live LCpeak',
    mobileLabel: '1s LCpeak',
    webxiOutput: 'LCpeak,1s (Seq 101/116)',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (1s Window)',
    definition: 'Greatest absolute instantaneous C-weighted sound pressure level during the latest 1-second interval.',
    idleLiveBehavior: 'Live rolling 1-second peak',
    measuringBehavior: 'Live rolling 1-second peak',
  ),
  SlmParamSpec(
    key: 'LCpeak (Meas)',
    desktopLabel: 'Total (Cumulative) LCpeak',
    mobileLabel: 'Total LCpeak',
    webxiOutput: 'LCpeak (Total) / Meas Max',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (Whole Run)',
    definition: 'Greatest absolute instantaneous C-weighted sound pressure recorded during the entire measurement.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Peak hold maximum (triggers Overload if > 143 dB)',
  ),
  SlmParamSpec(
    key: 'LZpeak (1s)',
    desktopLabel: '1-Second Live LZpeak',
    mobileLabel: '1s LZpeak',
    webxiOutput: 'LZpeak,1s (Seq 101/117)',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (1s Window)',
    definition: 'Greatest absolute instantaneous unweighted sound pressure level during the latest 1-second interval.',
    idleLiveBehavior: 'Live rolling 1-second peak',
    measuringBehavior: 'Live rolling 1-second peak',
  ),
  SlmParamSpec(
    key: 'LZpeak (Meas)',
    desktopLabel: 'Total (Cumulative) LZpeak',
    mobileLabel: 'Total LZpeak',
    webxiOutput: 'LZpeak (Total) / Meas Max',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (Whole Run)',
    definition: 'Greatest absolute instantaneous unweighted sound pressure recorded during the entire measurement.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Peak hold maximum across whole run',
  ),
  SlmParamSpec(
    key: 'LApeak (1s)',
    desktopLabel: '1-Second Live LApeak',
    mobileLabel: '1s LApeak',
    webxiOutput: 'LApeak,1s (Optional)',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (1s Window)',
    definition: 'Greatest absolute instantaneous A-weighted sound pressure level during 1-second interval.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Live rolling 1-second peak',
  ),
  SlmParamSpec(
    key: 'LApeak (Meas)',
    desktopLabel: 'Total (Cumulative) LApeak',
    mobileLabel: 'Total LApeak',
    webxiOutput: 'LApeak (Total) / Meas Max',
    category: 'Peak Sound Pressure',
    timeBasis: 'True Peak Rise Time < 50 µs (Whole Run)',
    definition: 'Greatest absolute instantaneous A-weighted sound pressure recorded during entire measurement.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Peak hold maximum across whole run',
  ),

  // 7. Measurement Extrema (Max & Min Watermarks)
  SlmParamSpec(
    key: 'LAFmax (Meas)',
    desktopLabel: 'Total (Cumulative) LAFmax',
    mobileLabel: 'Total LAFmax',
    webxiOutput: 'LAFmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Highest Fast A-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LCFmax (Meas)',
    desktopLabel: 'Total (Cumulative) LCFmax',
    mobileLabel: 'Total LCFmax',
    webxiOutput: 'LCFmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Highest Fast C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LZFmax (Meas)',
    desktopLabel: 'Total (Cumulative) LZFmax',
    mobileLabel: 'Total LZFmax',
    webxiOutput: 'LZFmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Highest Fast Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LAFmin (Meas)',
    desktopLabel: 'Total (Cumulative) LAFmin',
    mobileLabel: 'Total LAFmin',
    webxiOutput: 'LAFmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Lowest Fast A-weighted sound level reached during the measurement run (ambient background floor).',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LCFmin (Meas)',
    desktopLabel: 'Total (Cumulative) LCFmin',
    mobileLabel: 'Total LCFmin',
    webxiOutput: 'LCFmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Lowest Fast C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LZFmin (Meas)',
    desktopLabel: 'Total (Cumulative) LZFmin',
    mobileLabel: 'Total LZFmin',
    webxiOutput: 'LZFmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 125 ms (Hold over Measurement)',
    definition: 'Lowest Fast Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LASmax (Meas)',
    desktopLabel: 'Total (Cumulative) LASmax',
    mobileLabel: 'Total LASmax',
    webxiOutput: 'LASmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Highest Slow A-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LASmin (Meas)',
    desktopLabel: 'Total (Cumulative) LASmin',
    mobileLabel: 'Total LASmin',
    webxiOutput: 'LASmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Lowest Slow A-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LCSmax (Meas)',
    desktopLabel: 'Total (Cumulative) LCSmax',
    mobileLabel: 'Total LCSmax',
    webxiOutput: 'LCSmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Highest Slow C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LCSmin (Meas)',
    desktopLabel: 'Total (Cumulative) LCSmin',
    mobileLabel: 'Total LCSmin',
    webxiOutput: 'LCSmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Lowest Slow C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LZSmax (Meas)',
    desktopLabel: 'Total (Cumulative) LZSmax',
    mobileLabel: 'Total LZSmax',
    webxiOutput: 'LZSmax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Highest Slow Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LZSmin (Meas)',
    desktopLabel: 'Total (Cumulative) LZSmin',
    mobileLabel: 'Total LZSmin',
    webxiOutput: 'LZSmin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 1000 ms (Hold over Measurement)',
    definition: 'Lowest Slow Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LAImax (Meas)',
    desktopLabel: 'Total (Cumulative) LAImax',
    mobileLabel: 'Total LAImax',
    webxiOutput: 'LAImax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Highest Impulse A-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LAImin (Meas)',
    desktopLabel: 'Total (Cumulative) LAImin',
    mobileLabel: 'Total LAImin',
    webxiOutput: 'LAImin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Lowest Impulse A-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LCImax (Meas)',
    desktopLabel: 'Total (Cumulative) LCImax',
    mobileLabel: 'Total LCImax',
    webxiOutput: 'LCImax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Highest Impulse C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LCImin (Meas)',
    desktopLabel: 'Total (Cumulative) LCImin',
    mobileLabel: 'Total LCImin',
    webxiOutput: 'LCImin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Lowest Impulse C-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),
  SlmParamSpec(
    key: 'LZImax (Meas)',
    desktopLabel: 'Total (Cumulative) LZImax',
    mobileLabel: 'Total LZImax',
    webxiOutput: 'LZImax (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Highest Impulse Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Max hold watermark',
  ),
  SlmParamSpec(
    key: 'LZImin (Meas)',
    desktopLabel: 'Total (Cumulative) LZImin',
    mobileLabel: 'Total LZImin',
    webxiOutput: 'LZImin (Total) / Meas',
    category: 'Extrema (Max / Min)',
    timeBasis: 'τ = 35 ms / 1500 ms (Hold over Meas)',
    definition: 'Lowest Impulse Flat Z-weighted sound level reached during the measurement run.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Min hold watermark',
  ),

  // 8. Statistical Percentiles (LN)
  SlmParamSpec(
    key: 'LAF1',
    desktopLabel: 'Total Percentile LAF1',
    mobileLabel: 'Total LAF1',
    webxiOutput: 'LAF1 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 1% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF5',
    desktopLabel: 'Total Percentile LAF5',
    mobileLabel: 'Total LAF5',
    webxiOutput: 'LAF5 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 5% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF10',
    desktopLabel: 'Total Percentile LAF10',
    mobileLabel: 'Total LAF10',
    webxiOutput: 'LAF10 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 10% of the measurement duration (indicates peak noise events).',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF50',
    desktopLabel: 'Total Percentile LAF50',
    mobileLabel: 'Total LAF50',
    webxiOutput: 'LAF50 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 50% of the measurement duration (median acoustic energy).',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF90',
    desktopLabel: 'Total Percentile LAF90',
    mobileLabel: 'Total LAF90',
    webxiOutput: 'LAF90 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 90% of the measurement duration (standard background floor metric).',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF95',
    desktopLabel: 'Total Percentile LAF95',
    mobileLabel: 'Total LAF95',
    webxiOutput: 'LAF95 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 95% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAF99',
    desktopLabel: 'Total Percentile LAF99',
    mobileLabel: 'Total LAF99',
    webxiOutput: 'LAF99 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Fast level exceeded for 99% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAS10',
    desktopLabel: 'Total Percentile LAS10',
    mobileLabel: 'Total LAS10',
    webxiOutput: 'LAS10 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Slow level exceeded for 10% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAS50',
    desktopLabel: 'Total Percentile LAS50',
    mobileLabel: 'Total LAS50',
    webxiOutput: 'LAS50 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Slow level exceeded for 50% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LAS90',
    desktopLabel: 'Total Percentile LAS90',
    mobileLabel: 'Total LAS90',
    webxiOutput: 'LAS90 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'A-weighted Slow level exceeded for 90% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LCF10',
    desktopLabel: 'Total Percentile LCF10',
    mobileLabel: 'Total LCF10',
    webxiOutput: 'LCF10 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'C-weighted Fast level exceeded for 10% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LCF50',
    desktopLabel: 'Total Percentile LCF50',
    mobileLabel: 'Total LCF50',
    webxiOutput: 'LCF50 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'C-weighted Fast level exceeded for 50% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LCF90',
    desktopLabel: 'Total Percentile LCF90',
    mobileLabel: 'Total LCF90',
    webxiOutput: 'LCF90 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'C-weighted Fast level exceeded for 90% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LZF10',
    desktopLabel: 'Total Percentile LZF10',
    mobileLabel: 'Total LZF10',
    webxiOutput: 'LZF10 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'Flat Z-weighted Fast level exceeded for 10% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LZF50',
    desktopLabel: 'Total Percentile LZF50',
    mobileLabel: 'Total LZF50',
    webxiOutput: 'LZF50 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'Flat Z-weighted Fast level exceeded for 50% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),
  SlmParamSpec(
    key: 'LZF90',
    desktopLabel: 'Total Percentile LZF90',
    mobileLabel: 'Total LZF90',
    webxiOutput: 'LZF90 (Cumulative distribution)',
    category: 'Statistical Percentiles',
    timeBasis: 'Cumulative statistical distribution',
    definition: 'Flat Z-weighted Fast level exceeded for 90% of the measurement duration.',
    idleLiveBehavior: '--- / Last known distribution',
    measuringBehavior: 'Continuously updated cumulative percentile',
  ),

  // 9. Acoustic Differential Indicators
  SlmParamSpec(
    key: 'LAIeq - LAFeq',
    desktopLabel: 'Impulsive (LAIeq - LAFeq)',
    mobileLabel: 'KI (LAI - LAF)',
    webxiOutput: 'Derived from LAIeq and LAeq',
    category: 'Acoustic Indicators',
    timeBasis: 'Impulse vs Fast Energy Differential',
    definition: 'Difference between impulse-weighted Leq and fast-weighted Leq per ISO 1996-2 / DIN 45681 (KI penalty).',
    idleLiveBehavior: 'Live differential (LAI - LAF)',
    measuringBehavior: 'Cumulative differential (LAIeq - LAeq)',
  ),
  SlmParamSpec(
    key: 'LCFeq - LAFeq',
    desktopLabel: 'Low-Freq (LCFeq - LAFeq)',
    mobileLabel: 'LCFeq - LAFeq',
    webxiOutput: 'Derived from LCeq and LAeq',
    category: 'Acoustic Indicators',
    timeBasis: 'C-Weight vs A-Weight Differential',
    definition: 'Difference between C-weighted Leq and A-weighted Leq; values > 15 dB indicate severe low-frequency dominance.',
    idleLiveBehavior: 'Live differential (LCF - LAF)',
    measuringBehavior: 'Cumulative differential (LCeq - LAeq)',
  ),
  SlmParamSpec(
    key: 'LZeqTaiSIL',
    desktopLabel: 'Speech Interference (SIL)',
    mobileLabel: 'SIL (Speech)',
    webxiOutput: 'LZeqTaiSIL / Speech Index',
    category: 'Acoustic Indicators',
    timeBasis: 'Octave Band Arithmetic Mean',
    definition: 'Speech Interference Level calculated across octave bands per ISO 9921.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Cumulative speech interference level',
  ),
  SlmParamSpec(
    key: 'StdDev',
    desktopLabel: 'Acoustic Std Dev (StdDev)',
    mobileLabel: 'StdDev (σ)',
    webxiOutput: 'Standard Deviation (σ)',
    category: 'Acoustic Indicators',
    timeBasis: 'Statistical Standard Deviation',
    definition: 'Standard deviation of instantaneous sound pressure levels.',
    idleLiveBehavior: '--- (Unlogged/Template dependent)',
    measuringBehavior: 'Cumulative standard deviation',
  ),

  // 10. Occupational & Extended Compliance
  SlmParamSpec(
    key: 'SEL',
    desktopLabel: 'Sound Exposure Level (LAE)',
    mobileLabel: 'SEL (LAE)',
    webxiOutput: 'LAE / SEL',
    category: 'Occupational Health',
    timeBasis: 'Normalized to T0 = 1.0 s',
    definition: 'Sound Exposure Level (LAE) normalized to reference duration of 1 second.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Cumulative sound exposure level',
  ),
  SlmParamSpec(
    key: 'LCE',
    desktopLabel: 'Sound Exposure Level (LCE)',
    mobileLabel: 'LCE (Sound)',
    webxiOutput: 'LCE',
    category: 'Occupational Health',
    timeBasis: 'Normalized to T0 = 1.0 s',
    definition: 'C-weighted Sound Exposure Level normalized to 1 second.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Cumulative sound exposure level',
  ),
  SlmParamSpec(
    key: 'LZE',
    desktopLabel: 'Sound Exposure Level (LZE)',
    mobileLabel: 'LZE (Sound)',
    webxiOutput: 'LZE',
    category: 'Occupational Health',
    timeBasis: 'Normalized to T0 = 1.0 s',
    definition: 'Flat Z-weighted Sound Exposure Level normalized to 1 second.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Cumulative sound exposure level',
  ),
  SlmParamSpec(
    key: 'TWA',
    desktopLabel: 'Time-Weighted Average (8h)',
    mobileLabel: 'TWA (8-Hour)',
    webxiOutput: 'TWA (OSHA / NIOSH)',
    category: 'Occupational Health',
    timeBasis: '8-Hour Workday Projected',
    definition: 'Time-Weighted Average noise exposure projected over an 8-hour workday.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Cumulative 8-hour TWA projection',
  ),
  SlmParamSpec(
    key: 'DOSE',
    desktopLabel: 'Accumulated Noise Dose %',
    mobileLabel: 'Noise Dose %',
    webxiOutput: 'Dose % (OSHA / NIOSH)',
    category: 'Occupational Health',
    timeBasis: 'Percentage of Daily Allowable Limit',
    definition: 'Accumulated noise dose percentage relative to 100% daily exposure allowance.',
    idleLiveBehavior: '--- (Total sentinel -32768)',
    measuringBehavior: 'Cumulative dose accumulation percentage',
  ),
  SlmParamSpec(
    key: 'LAeq,mov',
    desktopLabel: 'Moving-Window Leq (Sliding)',
    mobileLabel: 'LAeq,mov',
    webxiOutput: 'Rolling Buffer Leq',
    category: 'Extended / Experimental',
    timeBasis: 'Sliding integration window (e.g. 5 min / 15 min)',
    definition: 'Continuous equivalent continuous sound level computed over a sliding temporal buffer.',
    idleLiveBehavior: 'Rolling moving Leq',
    measuringBehavior: 'Rolling moving Leq',
    isExperimental: true,
  ),
];

/// Opens the master SLM Parameter Reference Specification modal dialog.
void showSlmParameterReferenceDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => const SlmParameterReferenceDialog(),
  );
}

/// Interactive dialog rendering full HBK 2255 parameter mapping tables,
/// detector time constant physics, and Web-XI sequence architectures.
class SlmParameterReferenceDialog extends StatefulWidget {
  const SlmParameterReferenceDialog({super.key});

  @override
  State<SlmParameterReferenceDialog> createState() => _SlmParameterReferenceDialogState();
}

class _SlmParameterReferenceDialogState extends State<SlmParameterReferenceDialog> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Instantaneous Fast',
    'Instantaneous Slow',
    'Instantaneous Impulse',
    'Integrating Leq (1s)',
    'Cumulative Leq',
    'Peak Sound Pressure',
    'Extrema (Max / Min)',
    'Statistical Percentiles',
    'Acoustic Indicators',
    'Extended / Experimental',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final size = MediaQuery.sizeOf(context);

    final filteredSpecs = kMasterSlmParameterSpecs.where((spec) {
      if (_selectedCategory != 'All' && spec.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return spec.key.toLowerCase().contains(q) ||
          spec.desktopLabel.toLowerCase().contains(q) ||
          spec.mobileLabel.toLowerCase().contains(q) ||
          spec.webxiOutput.toLowerCase().contains(q) ||
          spec.definition.toLowerCase().contains(q);
    }).toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 960,
          maxHeight: size.height * 0.92,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: accent.withValues(alpha: 0.15),
                    child: Icon(Icons.table_chart, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HBK 2255 Sound Level Meter Parameter Reference',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'IEC 61672-1 Standard Definitions, Detector Physics, Cadences & Web-XI Mappings',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 20),

              // Acoustic Physics & Architecture Clarification Banner
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fundamental Metrological Clarifications (IEC 61672-1 & HBK 2255 Physical Hardware):',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '• Detector Time Constant (τ): Fast = 125 ms, Slow = 1000 ms, Impulse = 35 ms rise / 1500 ms decay. These are analog exponential integrator constants, NOT network packet timing.\n'
                            '• Telemetry Cadence: The live Web-XI sequence broadcasts instantaneous levels at 250 ms cadence (4 Hz), while logged sequences stream at 1 s intervals. "35ms" is a physical filter constant, never a network cadence.\n'
                            '• Leq Integration Duration: LAeq (1s) is a rolling sub-interval Leq. LAeq (Total) is cumulative over the measurement run. In idle/live mode, cumulative parameters are inactive and return sentinel -32768, displayed faithfully as "---".',
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.4,
                              color: isDark ? Colors.white70 : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Search & Category Filters
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 18),
                        hintText: 'Search parameter symbol, desktop label, or Web-XI key...',
                        hintStyle: const TextStyle(fontSize: 12),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      style: const TextStyle(fontSize: 12.5),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Category Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(cat, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = selected ? cat : 'All';
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),

              // Parameter Table List
              Expanded(
                child: Material(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ListView.separated(
                        itemCount: filteredSpecs.length,
                        separatorBuilder: (ctx, i) => Divider(
                          height: 1,
                          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                        ),
                        itemBuilder: (ctx, i) {
                          final spec = filteredSpecs[i];
                          return _buildParamRow(ctx, spec, isDark, accent);
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Bottom Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing ${filteredSpecs.length} of ${kMasterSlmParameterSpecs.length} parameters',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.copy, size: 15),
                        label: const Text('Copy Table to Clipboard', style: TextStyle(fontSize: 11.5)),
                        onPressed: () {
                          final buffer = StringBuffer();
                          buffer.writeln('Key\tDesktop Label\tMobile Label\tWeb-XI Output\tTime Basis\tDefinition\tIdle/Live Mode\tMeasuring Mode');
                          for (final s in filteredSpecs) {
                            buffer.writeln('${s.key}\t${s.desktopLabel}\t${s.mobileLabel}\t${s.webxiOutput}\t${s.timeBasis}\t${s.definition}\t${s.idleLiveBehavior}\t${s.measuringBehavior}');
                          }
                          Clipboard.setData(ClipboardData(text: buffer.toString()));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Parameter specification table copied to clipboard!'),
                              duration: Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Done', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParamRow(BuildContext context, SlmParamSpec spec, bool isDark, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Symbol Key Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: spec.isExperimental
                      ? Colors.amber.withValues(alpha: 0.15)
                      : accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: spec.isExperimental ? Colors.amberAccent : accent.withValues(alpha: 0.5),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  spec.key,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    color: spec.isExperimental ? Colors.amberAccent : (isDark ? Colors.white : const Color(0xFF0F172A)),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Category Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black12,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  spec.category,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Time Basis Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.4), width: 0.6),
                ),
                child: Text(
                  spec.timeBasis,
                  style: const TextStyle(fontSize: 9.5, color: Colors.blueAccent),
                ),
              ),
              const Spacer(),

              // Web-XI Sequence Reference
              Text(
                spec.webxiOutput,
                style: TextStyle(
                  fontSize: 10,
                  fontFamily: 'monospace',
                  color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Desktop & Mobile Labels
          Row(
            children: [
              Expanded(
                flex: 3,
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white : const Color(0xFF0F172A)),
                    children: [
                      const TextSpan(
                        text: 'Desktop: ',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      TextSpan(
                        text: spec.desktopLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : const Color(0xFF334155)),
                    children: [
                      const TextSpan(
                        text: 'Mobile: ',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      TextSpan(
                        text: spec.mobileLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Acoustic Standard Definition
          Text(
            spec.definition,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white70 : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),

          // Live vs Measuring Behavior
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_outline, size: 12, color: Colors.tealAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Live / Idle: ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        spec.idleLiveBehavior,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? Colors.white70 : const Color(0xFF334155),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.fiber_manual_record, size: 12, color: Colors.redAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Measuring: ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        spec.measuringBehavior,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? Colors.white70 : const Color(0xFF334155),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
