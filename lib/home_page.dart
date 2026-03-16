import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:country_flags/country_flags.dart';

void main() {
  runApp(const CurrencyApp());
}

class CurrencyApp extends StatelessWidget {
  const CurrencyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "World Currency Converter",
      theme: ThemeData(
        primaryColor: Colors.green,
        scaffoldBackgroundColor: Colors.grey.shade100,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  Map<String, dynamic> rates = {};
  List<Map<String, dynamic>> countries = [];
  List<Map<String, dynamic>> filteredCountries = [];

  String fromCountry = "";
  String fromCurrency = "";

  String toCountry = "";
  String toCurrency = "";

  double result = 0.0;
  bool ratesLoading = true;
  bool countriesLoading = true;

  @override
  void initState() {
    super.initState();
    fetchRates();
    fetchCountries();
  }

  /// Fetch all countries with currency (no flag URL needed)
  Future<void> fetchCountries() async {
    final List<Map<String, dynamic>> hardcoded = [
      {"name": "Afghanistan", "currency": "AFN"},
      {"name": "Albania", "currency": "ALL"},
      {"name": "Algeria", "currency": "DZD"},
      {"name": "Argentina", "currency": "ARS"},
      {"name": "Australia", "currency": "AUD"},
      {"name": "Austria", "currency": "EUR"},
      {"name": "Bangladesh", "currency": "BDT"},
      {"name": "Belgium", "currency": "EUR"},
      {"name": "Brazil", "currency": "BRL"},
      {"name": "Canada", "currency": "CAD"},
      {"name": "Chile", "currency": "CLP"},
      {"name": "China", "currency": "CNY"},
      {"name": "Colombia", "currency": "COP"},
      {"name": "Croatia", "currency": "EUR"},
      {"name": "Czech Republic", "currency": "CZK"},
      {"name": "Denmark", "currency": "DKK"},
      {"name": "Egypt", "currency": "EGP"},
      {"name": "Ethiopia", "currency": "ETB"},
      {"name": "Finland", "currency": "EUR"},
      {"name": "France", "currency": "EUR"},
      {"name": "Germany", "currency": "EUR"},
      {"name": "Ghana", "currency": "GHS"},
      {"name": "Greece", "currency": "EUR"},
      {"name": "Hong Kong", "currency": "HKD"},
      {"name": "Hungary", "currency": "HUF"},
      {"name": "India", "currency": "INR"},
      {"name": "Indonesia", "currency": "IDR"},
      {"name": "Iran", "currency": "IRR"},
      {"name": "Iraq", "currency": "IQD"},
      {"name": "Ireland", "currency": "EUR"},
      {"name": "Israel", "currency": "ILS"},
      {"name": "Italy", "currency": "EUR"},
      {"name": "Japan", "currency": "JPY"},
      {"name": "Jordan", "currency": "JOD"},
      {"name": "Kenya", "currency": "KES"},
      {"name": "Kuwait", "currency": "KWD"},
      {"name": "Malaysia", "currency": "MYR"},
      {"name": "Mexico", "currency": "MXN"},
      {"name": "Morocco", "currency": "MAD"},
      {"name": "Myanmar", "currency": "MMK"},
      {"name": "Nepal", "currency": "NPR"},
      {"name": "Netherlands", "currency": "EUR"},
      {"name": "New Zealand", "currency": "NZD"},
      {"name": "Nigeria", "currency": "NGN"},
      {"name": "Norway", "currency": "NOK"},
      {"name": "Oman", "currency": "OMR"},
      {"name": "Pakistan", "currency": "PKR"},
      {"name": "Philippines", "currency": "PHP"},
      {"name": "Poland", "currency": "PLN"},
      {"name": "Portugal", "currency": "EUR"},
      {"name": "Qatar", "currency": "QAR"},
      {"name": "Romania", "currency": "RON"},
      {"name": "Russia", "currency": "RUB"},
      {"name": "Saudi Arabia", "currency": "SAR"},
      {"name": "Singapore", "currency": "SGD"},
      {"name": "South Africa", "currency": "ZAR"},
      {"name": "South Korea", "currency": "KRW"},
      {"name": "Spain", "currency": "EUR"},
      {"name": "Sri Lanka", "currency": "LKR"},
      {"name": "Sweden", "currency": "SEK"},
      {"name": "Switzerland", "currency": "CHF"},
      {"name": "Taiwan", "currency": "TWD"},
      {"name": "Tanzania", "currency": "TZS"},
      {"name": "Thailand", "currency": "THB"},
      {"name": "Turkey", "currency": "TRY"},
      {"name": "Uganda", "currency": "UGX"},
      {"name": "Ukraine", "currency": "UAH"},
      {"name": "United Arab Emirates", "currency": "AED"},
      {"name": "United Kingdom", "currency": "GBP"},
      {"name": "United States", "currency": "USD"},
      {"name": "Vietnam", "currency": "VND"},
      {"name": "Zimbabwe", "currency": "ZWL"},
    ];

    hardcoded.sort((a, b) => a["name"]!.compareTo(b["name"]!));

    setState(() {
      countries = hardcoded;
      filteredCountries = List.from(hardcoded);
      countriesLoading = false;
    });
  }

  /// Fetch INR exchange rates with 1-hour cache
  Future<void> fetchRates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_rates');
      final cacheTime = prefs.getInt('cache_time') ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;

      // Use cache if less than 1 hour old
      if (cached != null && (now - cacheTime) < 3600000) {
        final data = jsonDecode(cached);
        setState(() {
          rates = Map<String, dynamic>.from(data);
          ratesLoading = false;
        });
        return;
      }

      // frankfurter.app — free, no key, very reliable
      final response = await http
          .get(Uri.parse("https://api.frankfurter.app/latest?from=INR"))
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body);

      final fetchedRates = Map<String, dynamic>.fromEntries(
        (data["rates"] as Map<String, dynamic>).entries.map(
              (e) => MapEntry(e.key.toUpperCase(), e.value),
        ),
      );

      // frankfurter doesn't include the base currency itself, add it manually
      fetchedRates["INR"] = 1.0;

      await prefs.setString('cached_rates', jsonEncode(fetchedRates));
      await prefs.setInt('cache_time', now);

      setState(() {
        rates = fetchedRates;
        ratesLoading = false;
      });
    } catch (e) {
      setState(() {
        ratesLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Rates error: $e"),
            duration: const Duration(seconds: 10),
          ),
        );
      }
    }
  }

  void convert() {
    final amount = double.tryParse(amountController.text) ?? 0;

    if (fromCurrency.isEmpty || toCurrency.isEmpty) return;

    final fromRate = rates[fromCurrency];
    final toRate = rates[toCurrency];

    if (fromRate == null || toRate == null) return;

    setState(() {
      // FROM → INR → TO
      result = amount / fromRate * toRate;
    });
  }

  void searchCountry(String value) {
    setState(() {
      filteredCountries = countries
          .where(
            (c) => c["name"].toLowerCase().contains(value.toLowerCase()),
      )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(24),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: AppBar(
              backgroundColor: Colors.white.withOpacity(0.25),
              elevation: 0,
              centerTitle: true,
              title: const Text(
                "World's Money Converter",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      body: (ratesLoading || countriesLoading)
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: Stack(
          children: [
            /// 🌄 Background Image
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage("assets/images/bgimage.jpg"),
                  fit: BoxFit.cover,
                ),
              ),
            ),

            /// 🌫️ Blur Layer
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                color: Colors.white.withOpacity(0.10),
              ),
            ),

            /// 🌟 Main UI
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  /// INPUT
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 6,
                    child: TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.currency_exchange),
                        hintText: "Enter Amount",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(16),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// SEARCH
                  TextField(
                    controller: searchController,
                    onChanged: searchCountry,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: "Search country",
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// COUNTRY LIST
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredCountries.length,
                      itemBuilder: (context, index) {
                        final country = filteredCountries[index];
                        final supported =
                        rates.containsKey(country["currency"]);

                        if (!supported) return const SizedBox();

                        return Card(
                          color: Colors.white.withOpacity(0.85),
                          child: ListTile(
                            /// ✅ Local flag from currency code — no network needed
                            leading: CountryFlag.fromCountryCode(
                              country["currency"],
                              width: 40,
                              height: 28,
                              borderRadius: 4,
                            ),
                            title: Text(country["name"]),
                            subtitle: Text(
                              "Currency: ${country["currency"]}",
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // FROM
                                IconButton(
                                  icon: const Icon(
                                    Icons.upload,
                                    color: Colors.blue,
                                  ),
                                  tooltip: "From currency",
                                  onPressed: () {
                                    setState(() {
                                      fromCountry = country["name"];
                                      fromCurrency = country["currency"];
                                    });
                                    convert();
                                  },
                                ),

                                // TO
                                IconButton(
                                  icon: const Icon(
                                    Icons.download,
                                    color: Colors.green,
                                  ),
                                  tooltip: "To currency",
                                  onPressed: () {
                                    setState(() {
                                      toCountry = country["name"];
                                      toCurrency = country["currency"];
                                    });
                                    convert();
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  /// RESULT
                  if (result > 0 &&
                      fromCountry.isNotEmpty &&
                      toCountry.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            "From $fromCountry ($fromCurrency) → To $toCountry ($toCurrency)",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            NumberFormat.currency(
                              symbol: "$toCurrency ",
                              decimalDigits: 2,
                            ).format(result),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}