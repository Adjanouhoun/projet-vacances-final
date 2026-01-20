import os
from pathlib import Path

# Définition des chemins absolus
BASE_DIR = Path(__file__).resolve().parent.parent.parent
DATA_DIR = BASE_DIR / "data"
RAW_DIR = DATA_DIR / "raw"
PROCESSED_DIR = DATA_DIR / "processed"

# Configuration PostgreSQL
DB_HOST = os.getenv("POSTGRES_VACANCES_HOST", "localhost")
DB_PORT = os.getenv("POSTGRES_VACANCES_PORT", "5433")
DB_NAME = os.getenv("POSTGRES_VACANCES_DB", "vacances")
DB_USER = os.getenv("POSTGRES_VACANCES_USER", "vacances_user")
DB_PASSWORD = os.getenv("POSTGRES_VACANCES_PASSWORD", "vacances_password")

DB_CONNECTION_STRING = f"postgresql+psycopg2://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"

# ✅ LIEN CORRIGÉ (Liste des Musées de France - Stable)
# Identifiant ressource : 29406189-15e9-4f2f-9e9d-d18649762198
DATATOURISME_URL = "https://www.data.gouv.fr/fr/datasets/r/29406189-15e9-4f2f-9e9d-d18649762198"

# Configuration TripAdvisor
TRIPADVISOR_CSV_PATH = RAW_DIR / "tripadvisor" / "tripadvisor_paris_reviews.csv"