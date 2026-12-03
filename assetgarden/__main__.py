"""`python -m assetgarden ...` runs the `ag` command line (the world's E key starts `ag edit` this way, with the
project's own Python, so the editor is a child the game can find and that ends with it)."""
from .cli import app

app(prog_name="ag")
