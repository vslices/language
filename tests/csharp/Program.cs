using System.Globalization;
using System.Numerics;

if (args.Length != 1)
    throw new ArgumentException("Provide Lean oracle TSV.");

var count = 0;
foreach (var line in File.ReadLines(args[0]))
{
    var fields = line.Split('\t');
    if (fields.Length < 2)
        throw new InvalidDataException("Invalid oracle row.");
    BigInteger Parse(string s) => BigInteger.Parse(s, CultureInfo.InvariantCulture);
    var input = fields[1..^1].Select(Parse).ToArray();
    var expected = Parse(fields[^1]);
    var actual = Generated.Invoke(fields[0], input);
    if (expected != actual)
        throw new Exception($"{fields[0]}({string.Join(", ", input)}): Lean={expected}, C#={actual}");
    count++;
}
if (count != 2348)
    throw new Exception($"Unexpected oracle size: {count}");

try
{
    Generated.Invoke("Fixture.identity", -BigInteger.One);
    throw new Exception("Nat boundary accepted a negative integer.");
}
catch (ArgumentOutOfRangeException)
{
    Console.WriteLine("PASS: negative Nat input rejected.");
}

try
{
    Generated.Invoke("Fixture.identity");
    throw new Exception("Incorrect arity accepted.");
}
catch (ArgumentException)
{
    Console.WriteLine("PASS: incorrect arity rejected.");
}

Console.WriteLine($"PASS: {count} differential cases (Lean vs C#).");
