# ucimlrepo (development version)

## New features

- Printing a fetched data set shows its size, the columns of each role, and
  where to find the rest. Printing iris used to take 638 lines.

- Messages say what went wrong. They pass on UCI's own explanation, such as the
  list of valid subject areas, and tell a data set that does not exist from one
  that has no file to import. An unknown name points to
  `list_available_datasets()`, because UCI only finds a name that matches in
  full.

- A download is given up once nothing has arrived for as many seconds as R's
  `timeout` option, so a server that goes quiet no longer blocks a script.

## Bug fixes

- `fetch_ucirepo()` returns the right columns when a file uses a column name more
  than once. It used to return the first of them each time. This changes the
  `features` of Parkinsons, Istanbul Stock Exchange, Diabetic Retinopathy Debrecen
  and Lymphography, and all `targets` of Stock Portfolio Performance, which were
  copies of its features.

- `fetch_ucirepo()` keeps every value in its row and column when rows have more or
  fewer values than the file has column names. It warns, because a name may be
  missing or wrong, and says which columns have none.

    - Lenses has the right `ids` and `features` now. Each used to hold the values
      of the next column.
    - Echocardiogram has 132 rows and no longer 133, because a long row is not
      broken in two.
    - Cylinder Bands, Hayes-Roth and Lymphography used to come without a warning.
    - Chess (King-Rook vs. King-Pawn), Statlog (Shuttle) and Gas Sensor Array Drift
      at Different Concentrations can be fetched. They used to stop with "argument
      is of length zero".

- Missing values are `NA`. UCI writes them as `NaN`, which `fetch_ucirepo()` used
  to return as the number `NaN`, or as the text `"NaN"` in a column of text,
  where `is.na()` does not find it. An empty cell in a column of text is `NA`
  now too. This changes the type of some columns: whole numbers with gaps are
  integer, and a column with nothing but gaps is logical. So is `temper-rolling`
  in Annealing, where the only value besides the gaps is `T`.

- `fetch_ucirepo()` works in an R session that does not use UTF-8. Some data sets,
  such as Gender by Name, used to stop there with "undefined columns selected".

- `fetch_ucirepo()` gives a message and an empty result when the data file
  cannot be downloaded. It used to stop with "argument is of length zero".

- `list_available_datasets()` returns plain columns, `id` as an integer and the
  others as text. They were lists, so sorting by name or saving the result with
  `write.csv()` failed.

- The printed list keeps each data set on one line, and part of a list can be
  printed too.

## Documentation

- Three vignettes, written in Quarto: "Getting Started with ucimlrepo", "Inside a
  Fetched Data Set" and "From UCI Data to a Model". They show real replies from
  UCI that are saved in the package, so they build without a connection.

- Four annotated diagrams show the way from UCI to a model, the parts of a
  fetched data set, how a variable's role decides where its column goes, and
  what each message means. All come in a light and a dark version.

- A new hex logo, light and dark, still and animated.

- The website has a dark mode, the guides above, and a reference grouped by task.
  Notes from the README show up as boxes there, and no longer as `[!NOTE]`.

- The help pages describe R data frames and the fields that UCI really sends.
  They also no longer say that part of a name is enough for `fetch_ucirepo()`.

# ucimlrepo 0.0.2

## Features

- Improved graceful errors for `fetch_ucirepo()` and `list_available_datasets()`
  when resources are not found/available. ([#3](https://github.com/coatless-rpkg/ucimlrepo/issues/3),
  thanks Prof. Ripley!)
- Speed up `fetch_ucirepo()` for large data frames by switching to using base 
  functionals instead of growing a vector in a loop while sorting variable roles.
  ([#6](https://github.com/coatless-rpkg/ucimlrepo/pull/6))
  
## Bug fixes

- Fixed internal subset issue with `fetch_ucirepo()` when metadata from the
  repository had whitespace characters in the variable names. ([#2](https://github.com/coatless-rpkg/ucimlrepo/issues/2))

# ucimlrepo 0.0.1

## Features

- `fetch_ucirepo()`: Download a dataset from the UCI ML Repository.
- `list_available_datasets()`: List all available datasets from the UCI ML Repository.

