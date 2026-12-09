/// Static metadata for a tradable stock.
class StockInfo {
  const StockInfo(this.symbol, this.name, this.referencePricePaise);

  final String symbol;
  final String name;

  /// Previous close. Change and change % are measured against this, and the
  /// mock feed starts here.
  final int referencePricePaise;
}

/// The 10 stocks used throughout the app.
const List<StockInfo> kStocks = [
  StockInfo('RELIANCE', 'Reliance Industries', 142550),
  StockInfo('TCS', 'Tata Consultancy Services', 341020),
  StockInfo('INFY', 'Infosys', 158040),
  StockInfo('HDFCBANK', 'HDFC Bank', 172580),
  StockInfo('ICICIBANK', 'ICICI Bank', 138560),
  StockInfo('SBIN', 'State Bank of India', 81525),
  StockInfo('ITC', 'ITC', 41235),
  StockInfo('LT', 'Larsen & Toubro', 362075),
  StockInfo('BHARTIARTL', 'Bharti Airtel', 194510),
  StockInfo('AXISBANK', 'Axis Bank', 116090),
];

final Map<String, StockInfo> kStocksBySymbol = {
  for (final stock in kStocks) stock.symbol: stock,
};

bool isKnownSymbol(String symbol) => kStocksBySymbol.containsKey(symbol);
