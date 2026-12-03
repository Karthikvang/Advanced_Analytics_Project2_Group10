# Advanced_Analytics_Project2_Group10
Which chart hits become the biggest hits? This project uses the Spotify top hits 1999-2020 dataset (`songs_normalize.csv`, ~2,000 songs) and defines a hit as a song in the top 15% of Spotify popularity. Six models (logistic regression, KNN, ANN, SVM, decision tree, random forest) are each improved in stages and then combined in a stacked decision tree.

Knit `09_Clean_Data.Rmd` first (it creates the `rds/` files), then any model file, or knit `00_Report.Rmd` for the full report. Shared helper functions live in `helpers.R`.
