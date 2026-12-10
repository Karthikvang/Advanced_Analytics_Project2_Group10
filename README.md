# Advanced_Analytics_Project2_Group10
Which chart hits become the biggest hits? This project uses the Spotify top hits 1999-2020 dataset (`songs_normalize.csv`, ~2,000 songs) and defines a hit as a song at or above the 85th percentile of Spotify popularity within its release year (about 17% of songs, because songs tied at the cutoff all count as hits). Six models (logistic regression, KNN, ANN, SVM, decision tree, random forest) are each improved in stages and then combined in a stacked decision tree.

Knit `09_Clean_Data.Rmd` first (it creates the `rds/` files), then any model file, or knit `00_Report.Rmd` for the full report. Shared helper functions live in `helpers.R`.

## Hit definition
A song is a **hit** when its Spotify popularity reaches the 85th percentile **among songs released in the same year**. That would be the top 15%, but popularity is a whole number and every song tied at the cutoff counts as a hit, so about 17% of songs are hits. Release year is left out of the predictors. With one overall cutoff, newer songs are far more often "hits" because Spotify popularity rewards recent streaming; the data section of the report explains this with graphs.
