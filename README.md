

<!-- README.md is generated from README.qmd. Please edit that file -->

# ucimlrepo <a href="https://r-pkg.thecoatlessprofessor.com/ucimlrepo/"><picture><source media="(prefers-color-scheme: dark)" srcset="man/figures/ucimlrepo-animated-logo-dark.svg"><img src="man/figures/ucimlrepo-animated-logo.svg" width="170" align="right" alt="The ucimlrepo logo: a table rises out of an archive box, with three blue feature columns and a gold target column that stands a little apart"/></picture></a>

<!-- badges: start -->

[![R-CMD-check](https://github.com/coatless-rpkg/ucimlrepo/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/coatless-rpkg/ucimlrepo/actions/workflows/R-CMD-check.yaml)
[![CRAN
status](https://www.r-pkg.org/badges/version/ucimlrepo)](https://CRAN.R-project.org/package=ucimlrepo)
<!-- badges: end -->

Find data sets in the [UC Irvine Machine Learning
Repository](https://archive.ics.uci.edu/) and fetch them into R. The
columns that a model learns from come back apart from the one it
predicts, together with what UCI knows about each of them.

<picture><source srcset="man/figures/find-fetch-use-dark.svg" media="(prefers-color-scheme: dark)" /><img src="man/figures/find-fetch-use.svg" alt="Three steps from UCI to R. 1, Find: list_available_datasets(search = &quot;auto&quot;) lists two data sets, 9 Auto MPG and 10 Automobile. 2, Fetch: fetch_ucirepo(id = 9) downloads the data file and what UCI records about it, drawn as a table rising out of an archive box. 3, Use: the result keeps seven feature columns, in blue, apart from one target column, mpg, in gold." /></picture>

> [!IMPORTANT]
>
> This package is an unofficial port of the [Python `ucimlrepo`
> package](https://github.com/uci-ml-repo/ucimlrepo).

## Install

Install the released version from CRAN:

``` r
install.packages("ucimlrepo")
```

Or the development version from GitHub:

``` r
# install.packages("pak")
pak::pak("coatless-rpkg/ucimlrepo")
```

## Use

Search for a data set, then fetch it by its ID:

``` r
library(ucimlrepo)

list_available_datasets(search = "auto")
#> 2 UCI data sets for search "auto"
#> 
#>  id  name
#>   9  Auto MPG
#>  10  Automobile
#> 
#> More columns: url
#> To fetch one: fetch_ucirepo(id = 9)

auto <- fetch_ucirepo(id = 9)
auto
#> UCI data set 9: Auto MPG
#> 398 rows, 9 columns
#> 
#> $data$ids        1 column: car_name
#> $data$features   7 columns: displacement, cylinders, horsepower, weight,
#>                  acceleration, model_year, origin
#> $data$targets    1 column: mpg
#> $data$original   9 columns: all of the above
#> $variables       what each column means
#> $metadata        where the data comes from
```

The features and the target are ordinary data frames:

``` r
head(auto$data$features)
#>   displacement cylinders horsepower weight acceleration model_year origin
#> 1          307         8        130   3504         12.0         70      1
#> 2          350         8        165   3693         11.5         70      1
#> 3          318         8        150   3436         11.0         70      1
#> 4          304         8        150   3433         12.0         70      1
#> 5          302         8        140   3449         10.5         70      1
#> 6          429         8        198   4341         10.0         70      1
head(auto$data$targets)
#>   mpg
#> 1  18
#> 2  15
#> 3  18
#> 4  16
#> 5  17
#> 6  15
```

> [!NOTE]
>
> UCI has close to 700 data sets, and about a third of them have a file
> that can be imported. `list_available_datasets()` lists those. To ask
> for another one, comment on the [issue in the upstream
> repository](https://github.com/uci-ml-repo/ucimlrepo/issues/9).

## Learn more

- [Getting
  Started](https://r-pkg.thecoatlessprofessor.com/ucimlrepo/articles/getting-started.html):
  find, fetch and use a data set, and what to do when nothing comes back
- [Inside a Fetched Data
  Set](https://r-pkg.thecoatlessprofessor.com/ucimlrepo/articles/inside-a-data-set.html):
  every part of the result
- [From UCI Data to a
  Model](https://r-pkg.thecoatlessprofessor.com/ucimlrepo/articles/from-data-to-model.html):
  a full example, from codes and missing values to checking predictions

For a few UCI data sets that come with help pages and need no
connection, see the
[`ucidata`](https://github.com/coatless-rpkg/ucidata) package.
