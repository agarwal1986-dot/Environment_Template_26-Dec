# ============================================================================
# technical_indicators.py
# Agentic mStock Trading Platform - Hybrid Technical Indicators Module
# ============================================================================
# PURPOSE:
#   This module provides a unified interface for technical indicator calculations
#   using both TA-Lib (C-based, high performance) and pandas-ta (Python-based,
#   flexible). It implements a hybrid strategy where TA-Lib is used for real-time
#   performance-critical calculations, and pandas-ta is used for ML feature
#   engineering and unique indicators.
#
# ARCHITECTURE:
#   - Real-Time Trading: Uses TA-Lib for <1ms indicator calculations
#   - ML Feature Engineering: Uses pandas-ta for flexible indicator combinations
#   - Batch Processing (EOD): Uses TA-Lib for fast bulk calculations
#   - Automatic Fallback: Falls back to available library if one is missing
#
# USAGE:
#   # Real-time trading signals
#   indicators = TechnicalIndicators(mode="realtime", prefer="talib")
#   rsi = indicators.rsi(close_prices, period=14)
#
#   # ML feature engineering
#   indicators = TechnicalIndicators(mode="ml", prefer="pandas-ta")
#   supertrend = indicators.supertrend(high, low, close)
#
#   # Batch processing (EOD)
#   indicators = TechnicalIndicators(mode="batch", prefer="talib")
#   all_indicators = indicators.calculate_all_indicators(ohlcv_data)
#
# DEPENDENCIES:
#   - TA-Lib: C library + Python bindings (for real-time performance)
#   - pandas-ta: Pure Python library (for ML flexibility)
#   - numpy: For array operations
#   - pandas: For DataFrame operations (pandas-ta)
#
# PERFORMANCE:
#   - TA-Lib: <1ms per indicator (C implementation)
#   - pandas-ta: ~1-5ms per indicator (NumPy-based)
#   - Batch processing: TA-Lib is 3-4x faster for bulk calculations
# ============================================================================

from typing import Literal, Optional, Union
import numpy as np
import pandas as pd

# Try to import both libraries with graceful fallback
try:
    import talib
    HAS_TALIB = True
except ImportError:
    HAS_TALIB = False
    talib = None

try:
    import pandas_ta as ta
    HAS_PANDAS_TA = True
except ImportError:
    HAS_PANDAS_TA = False
    ta = None


class TechnicalIndicators:
    """
    Hybrid technical indicators interface.

    Provides unified API for both TA-Lib and pandas-ta libraries, automatically
    selecting the best library based on operation mode and performance requirements.

    Strategy:
    - Real-time trading: Prefers TA-Lib (fastest, <1ms per indicator)
    - ML feature engineering: Prefers pandas-ta (flexible, unique indicators)
    - Batch processing (EOD): Prefers TA-Lib (fastest bulk calculations)
    - Automatic fallback: Uses available library if preferred one is missing

    Examples:
        >>> # Real-time signal generation
        >>> indicators = TechnicalIndicators(mode="realtime", prefer="talib")
        >>> rsi = indicators.rsi(close_prices, period=14)  # <1ms
        >>>
        >>> # ML feature engineering
        >>> indicators = TechnicalIndicators(mode="ml", prefer="pandas-ta")
        >>> supertrend = indicators.supertrend(high, low, close)  # Unique indicator
        >>>
        >>> # Batch processing (EOD)
        >>> indicators = TechnicalIndicators(mode="batch", prefer="talib")
        >>> all_indicators = indicators.calculate_all_indicators(ohlcv_data)
    """

    def __init__(
        self,
        prefer: Literal["talib", "pandas-ta", "auto"] = "auto",
        mode: Literal["realtime", "ml", "batch"] = "realtime"
    ):
        """
        Initialize technical indicators handler.

        Args:
            prefer: Preferred library ("talib", "pandas-ta", or "auto")
            mode: Operation mode ("realtime", "ml", or "batch")
                - "realtime": Real-time trading signals (prefers TA-Lib)
                - "ml": ML feature engineering (prefers pandas-ta)
                - "batch": Batch processing, EOD calculations (prefers TA-Lib)

        Raises:
            RuntimeError: If no technical analysis library is available
        """
        self.mode = mode
        self.prefer = prefer

        # Determine which library to use based on mode and preference
        if mode == "realtime":
            # Real-time: Prefer TA-Lib for performance (<1ms per indicator)
            self.use_talib = HAS_TALIB and (prefer in ["talib", "auto"])
            self.use_pandas_ta = HAS_PANDAS_TA and not self.use_talib
        elif mode == "ml":
            # ML: Prefer pandas-ta for flexibility and unique indicators
            self.use_pandas_ta = HAS_PANDAS_TA and (prefer in ["pandas-ta", "auto"])
            self.use_talib = HAS_TALIB and not self.use_pandas_ta
        elif mode == "batch":
            # Batch/EOD: Prefer TA-Lib for fastest bulk calculations
            self.use_talib = HAS_TALIB and (prefer in ["talib", "auto"])
            self.use_pandas_ta = HAS_PANDAS_TA and not self.use_talib
        else:
            raise ValueError(f"Invalid mode: {mode}. Must be 'realtime', 'ml', or 'batch'")

        if not (self.use_talib or self.use_pandas_ta):
            raise RuntimeError(
                "No technical analysis library available. "
                "Install TA-Lib or pandas-ta: poetry install --with indicators"
            )

    # ============================================================
    # Real-Time Indicators (TA-Lib Preferred)
    # ============================================================

    def rsi(
        self,
        close: np.ndarray,
        period: int = 14
    ) -> np.ndarray:
        """
        Calculate RSI (Relative Strength Index).

        RSI measures the speed and magnitude of price changes. Values range from
        0 to 100, with RSI > 70 indicating overbought conditions and RSI < 30
        indicating oversold conditions.

        Args:
            close: Array of closing prices
            period: Period for RSI calculation (default: 14)

        Returns:
            Array of RSI values (same length as input, NaN for first 'period' values)

        Performance:
            - TA-Lib: <1ms for typical arrays
            - pandas-ta: ~1-5ms for typical arrays

        Example:
            >>> indicators = TechnicalIndicators(mode="realtime")
            >>> rsi = indicators.rsi(close_prices, period=14)
            >>> if rsi[-1] < 30:
            ...     print("Oversold condition detected")
        """
        if self.use_talib:
            return talib.RSI(close, timeperiod=period)
        elif self.use_pandas_ta:
            df = pd.DataFrame({'close': close})
            result = ta.rsi(df['close'], length=period)
            return result.values if hasattr(result, 'values') else result
        else:
            raise RuntimeError("No library available for RSI calculation")

    def macd(
        self,
        close: np.ndarray,
        fastperiod: int = 12,
        slowperiod: int = 26,
        signalperiod: int = 9
    ) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """
        Calculate MACD (Moving Average Convergence Divergence).

        MACD is a trend-following momentum indicator that shows the relationship
        between two moving averages of prices. It consists of:
        - MACD line: Difference between fast and slow EMAs
        - Signal line: EMA of MACD line
        - Histogram: Difference between MACD and signal lines

        Args:
            close: Array of closing prices
            fastperiod: Fast EMA period (default: 12)
            slowperiod: Slow EMA period (default: 26)
            signalperiod: Signal EMA period (default: 9)

        Returns:
            Tuple of (macd, signal, histogram) arrays

        Example:
            >>> indicators = TechnicalIndicators(mode="realtime")
            >>> macd, signal, hist = indicators.macd(close_prices)
            >>> if macd[-1] > signal[-1] and hist[-1] > 0:
            ...     print("Bullish MACD crossover")
        """
        if self.use_talib:
            macd, signal, histogram = talib.MACD(
                close,
                fastperiod=fastperiod,
                slowperiod=slowperiod,
                signalperiod=signalperiod
            )
            return macd, signal, histogram
        elif self.use_pandas_ta:
            df = pd.DataFrame({'close': close})
            result = ta.macd(
                df['close'],
                fast=fastperiod,
                slow=slowperiod,
                signal=signalperiod
            )
            # pandas-ta returns DataFrame with multiple columns
            macd_col = f'MACD_{fastperiod}_{slowperiod}_{signalperiod}'
            signal_col = f'MACDs_{fastperiod}_{slowperiod}_{signalperiod}'
            hist_col = f'MACDh_{fastperiod}_{slowperiod}_{signalperiod}'
            return (
                result[macd_col].values,
                result[signal_col].values,
                result[hist_col].values
            )
        else:
            raise RuntimeError("No library available for MACD calculation")

    def atr(
        self,
        high: np.ndarray,
        low: np.ndarray,
        close: np.ndarray,
        period: int = 14
    ) -> np.ndarray:
        """
        Calculate ATR (Average True Range).

        ATR measures market volatility by calculating the average of true ranges
        over a specified period. Higher ATR indicates higher volatility.
        Used for market regime detection and position sizing.

        Args:
            high: Array of high prices
            low: Array of low prices
            close: Array of closing prices
            period: Period for ATR calculation (default: 14)

        Returns:
            Array of ATR values

        Example:
            >>> indicators = TechnicalIndicators(mode="realtime")
            >>> atr = indicators.atr(high, low, close, period=14)
            >>> volatility_regime = "high" if atr[-1] > np.mean(atr[-20:]) else "low"
        """
        if self.use_talib:
            return talib.ATR(high, low, close, timeperiod=period)
        elif self.use_pandas_ta:
            df = pd.DataFrame({
                'high': high,
                'low': low,
                'close': close
            })
            result = ta.atr(df['high'], df['low'], df['close'], length=period)
            return result.values if hasattr(result, 'values') else result
        else:
            raise RuntimeError("No library available for ATR calculation")

    def adx(
        self,
        high: np.ndarray,
        low: np.ndarray,
        close: np.ndarray,
        period: int = 14
    ) -> np.ndarray:
        """
        Calculate ADX (Average Directional Index).

        ADX measures trend strength without regard to direction. Values above 25
        indicate a strong trend, while values below 20 indicate a weak trend or
        ranging market. Used for market regime detection.

        Args:
            high: Array of high prices
            low: Array of low prices
            close: Array of closing prices
            period: Period for ADX calculation (default: 14)

        Returns:
            Array of ADX values (0-100 scale)

        Example:
            >>> indicators = TechnicalIndicators(mode="realtime")
            >>> adx = indicators.adx(high, low, close)
            >>> trend_strength = "strong" if adx[-1] > 25 else "weak"
        """
        if self.use_talib:
            return talib.ADX(high, low, close, timeperiod=period)
        elif self.use_pandas_ta:
            df = pd.DataFrame({
                'high': high,
                'low': low,
                'close': close
            })
            result = ta.adx(df['high'], df['low'], df['close'], length=period)
            return result.values if hasattr(result, 'values') else result
        else:
            raise RuntimeError("No library available for ADX calculation")

    def bollinger_bands(
        self,
        close: np.ndarray,
        period: int = 20,
        nbdevup: float = 2.0,
        nbdevdn: float = 2.0
    ) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """
        Calculate Bollinger Bands.

        Bollinger Bands consist of:
        - Upper band: SMA + (standard deviation * multiplier)
        - Middle band: Simple moving average
        - Lower band: SMA - (standard deviation * multiplier)

        Prices touching upper band may indicate overbought, lower band oversold.

        Args:
            close: Array of closing prices
            period: Period for moving average (default: 20)
            nbdevup: Standard deviation multiplier for upper band (default: 2.0)
            nbdevdn: Standard deviation multiplier for lower band (default: 2.0)

        Returns:
            Tuple of (upper_band, middle_band, lower_band) arrays

        Example:
            >>> indicators = TechnicalIndicators(mode="realtime")
            >>> upper, middle, lower = indicators.bollinger_bands(close_prices)
            >>> if close[-1] > upper[-1]:
            ...     print("Price above upper Bollinger Band - potential reversal")
        """
        if self.use_talib:
            upper, middle, lower = talib.BBANDS(
                close,
                timeperiod=period,
                nbdevup=nbdevup,
                nbdevdn=nbdevdn
            )
            return upper, middle, lower
        elif self.use_pandas_ta:
            df = pd.DataFrame({'close': close})
            result = ta.bbands(
                df['close'],
                length=period,
                std=nbdevup
            )
            return (
                result[f'BBU_{period}_{nbdevup}'].values,
                result[f'BBM_{period}_{nbdevup}'].values,
                result[f'BBL_{period}_{nbdevup}'].values
            )
        else:
            raise RuntimeError("No library available for Bollinger Bands")

    # ============================================================
    # ML-Specific Indicators (pandas-ta Preferred)
    # ============================================================

    def supertrend(
        self,
        high: np.ndarray,
        low: np.ndarray,
        close: np.ndarray,
        period: int = 10,
        multiplier: float = 3.0
    ) -> tuple[np.ndarray, np.ndarray]:
        """
        Calculate SuperTrend indicator.

        SuperTrend is a unique indicator available in pandas-ta that combines
        ATR and price action to identify trend direction. Useful for ML feature
        engineering as it provides clear trend signals.

        Args:
            high: Array of high prices
            low: Array of low prices
            close: Array of closing prices
            period: Period for ATR calculation (default: 10)
            multiplier: ATR multiplier (default: 3.0)

        Returns:
            Tuple of (supertrend_values, direction) arrays
            - direction: 1 for uptrend, -1 for downtrend

        Note:
            Falls back to TA-Lib ATR-based approximation if pandas-ta unavailable

        Example:
            >>> indicators = TechnicalIndicators(mode="ml")
            >>> supertrend, direction = indicators.supertrend(high, low, close)
            >>> if direction[-1] == 1:
            ...     print("Uptrend detected")
        """
        if self.use_pandas_ta:
            df = pd.DataFrame({
                'high': high,
                'low': low,
                'close': close
            })
            result = ta.supertrend(
                df['high'],
                df['low'],
                df['close'],
                length=period,
                multiplier=multiplier
            )
            return (
                result[f'SUPERT_{period}_{multiplier}'].values,
                result[f'SUPERTd_{period}_{multiplier}'].values
            )
        elif self.use_talib:
            # Fallback: Use ATR-based approximation
            atr = self.atr(high, low, close, period)
            hl_avg = (high + low) / 2
            upper_band = hl_avg + (multiplier * atr)
            lower_band = hl_avg - (multiplier * atr)
            # Simplified supertrend calculation
            supertrend = np.where(close > upper_band, upper_band, lower_band)
            direction = np.where(close > supertrend, 1, -1)
            return supertrend, direction
        else:
            raise RuntimeError("No library available for SuperTrend")

    # ============================================================
    # Batch Processing Helpers (EOD Calculations)
    # ============================================================

    def calculate_all_indicators(
        self,
        ohlcv: np.ndarray,
        indicators: Optional[list[str]] = None
    ) -> dict[str, np.ndarray]:
        """
        Calculate multiple indicators at once (batch processing).

        Optimized for end-of-day (EOD) batch processing where we need to calculate
        indicators for all symbols and time windows (3-5 minute candles). Uses
        TA-Lib for fastest bulk calculations.

        This is used for:
        - EOD batch processing of daily candles (3-5 min aggregations)
        - Storing indicators in vector DB (Qdrant) and hot DB (FAISS)
        - Feature engineering for ML model training

        Args:
            ohlcv: OHLCV data array, shape (N, 5) where columns are [Open, High, Low, Close, Volume]
            indicators: List of indicator names to calculate. If None, calculates all standard indicators.
                Available: 'rsi', 'macd', 'atr', 'adx', 'bollinger'

        Returns:
            Dictionary mapping indicator names to their calculated values

        Performance:
            - TA-Lib: ~5-10ms for all indicators on typical OHLCV array
            - pandas-ta: ~20-40ms for all indicators on typical OHLCV array

        Example:
            >>> # EOD batch processing for 3-5 minute candles
            >>> indicators = TechnicalIndicators(mode="batch", prefer="talib")
            >>> ohlcv_data = np.array([...])  # Shape: (N, 5)
            >>> all_indicators = indicators.calculate_all_indicators(ohlcv_data)
            >>> # Store in vector DB and hot DB
            >>> store_to_qdrant(all_indicators)
            >>> store_to_faiss(all_indicators)
        """
        if indicators is None:
            indicators = ['rsi', 'macd', 'atr', 'adx', 'bollinger']

        results = {}
        high = ohlcv[:, 1]
        low = ohlcv[:, 2]
        close = ohlcv[:, 3]

        for indicator in indicators:
            if indicator == 'rsi':
                results['rsi'] = self.rsi(close)
            elif indicator == 'macd':
                macd, signal, hist = self.macd(close)
                results['macd'] = macd
                results['macd_signal'] = signal
                results['macd_hist'] = hist
            elif indicator == 'atr':
                results['atr'] = self.atr(high, low, close)
            elif indicator == 'adx':
                results['adx'] = self.adx(high, low, close)
            elif indicator == 'bollinger':
                upper, middle, lower = self.bollinger_bands(close)
                results['bb_upper'] = upper
                results['bb_middle'] = middle
                results['bb_lower'] = lower

        return results

    def calculate_indicators_for_candles(
        self,
        candles: dict[str, np.ndarray],
        indicators: Optional[list[str]] = None
    ) -> dict[str, dict[str, np.ndarray]]:
        """
        Calculate indicators for multiple symbols' candles (EOD batch processing).

        Optimized for end-of-day processing where we have 3-5 minute candles for
        all symbols. Calculates indicators for each symbol and returns organized
        results ready for vector DB storage.

        Args:
            candles: Dictionary mapping symbol names to OHLCV arrays
                Example: {'NSE:RELIANCE': ohlcv_array, 'NSE:TCS': ohlcv_array, ...}
            indicators: List of indicator names to calculate (default: all standard)

        Returns:
            Dictionary mapping symbol names to their indicator dictionaries
            Example: {'NSE:RELIANCE': {'rsi': [...], 'macd': [...], ...}, ...}

        Example:
            >>> # EOD: Process all symbols' 5-minute candles
            >>> indicators = TechnicalIndicators(mode="batch", prefer="talib")
            >>> candles = load_daily_candles(date='2025-01-27', interval='5m')
            >>> all_indicators = indicators.calculate_indicators_for_candles(candles)
            >>> # Store in Qdrant and FAISS
            >>> for symbol, indicator_data in all_indicators.items():
            ...     store_to_vector_db(symbol, indicator_data)
            ...     store_to_hot_db(symbol, indicator_data)
        """
        results = {}
        for symbol, ohlcv in candles.items():
            results[symbol] = self.calculate_all_indicators(ohlcv, indicators)
        return results

