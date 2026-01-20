import pandas as pd
from sqlalchemy import create_engine, text
from src.config.settings import DB_CONNECTION_STRING

class Database:
    """
    Classe utilitaire pour gérer les connexions à la base de données PostgreSQL.
    """
    
    def __init__(self):
        self.engine = create_engine(DB_CONNECTION_STRING)

    def upload_data(self, df: pd.DataFrame, table_name: str, if_exists: str = 'append'):
        """
        Charge un DataFrame Pandas dans une table PostgreSQL.
        
        :param df: Le DataFrame à charger
        :param table_name: Le nom de la table cible
        :param if_exists: Comportement si la table existe ('fail', 'replace', 'append')
        """
        try:
            with self.engine.connect() as connection:
                df.to_sql(table_name, con=connection, if_exists=if_exists, index=False)
                print(f"✅ Données chargées avec succès dans la table '{table_name}' ({len(df)} lignes).")
        except Exception as e:
            print(f"❌ Erreur lors du chargement dans '{table_name}': {e}")
            raise e

    def fetch_data(self, query: str) -> pd.DataFrame:
        """
        Exécute une requête SQL et retourne le résultat sous forme de DataFrame.
        
        :param query: La requête SQL SELECT
        :return: DataFrame contenant les résultats
        """
        try:
            with self.engine.connect() as connection:
                return pd.read_sql(text(query), connection)
        except Exception as e:
            print(f"❌ Erreur lors de la lecture des données: {e}")
            raise e

    def execute_query(self, query: str):
        """
        Exécute une requête SQL brute (UPDATE, DELETE, TRUNCATE) sans retour de données.
        """
        try:
            with self.engine.connect() as connection:
                connection.execute(text(query))
                connection.commit()
                print("✅ Requête exécutée avec succès.")
        except Exception as e:
            print(f"❌ Erreur d'exécution SQL: {e}")
            raise e