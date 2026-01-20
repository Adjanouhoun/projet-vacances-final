from airflow import DAG
from airflow.operators.python import PythonOperator
from datetime import datetime, timedelta
import sys
import os

# -----------------------------------------------------------
# 🔧 ESSENTIEL : On ajoute la racine du projet au PATH
# Pour qu'Airflow trouve le dossier 'src' dans le conteneur
# -----------------------------------------------------------
sys.path.append('/opt/airflow')

# Importation des modules
try:
    from src.etl.datatourisme.extract import extract_datatourisme
    from src.etl.datatourisme.transform import transform_datatourisme
    from src.etl.datatourisme.load import load_datatourisme
except ImportError as e:
    print(f"❌ Erreur d'import dans le DAG : {e}")

default_args = {
    'owner': 'amadou',
    'depends_on_past': False,
    'email_on_failure': False,
    'email_on_retry': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

with DAG(
    'vacances_pipeline',
    default_args=default_args,
    description='ETL Itinéraire de Vacances (DataTourisme -> PostGIS)',
    schedule_interval='0 2 * * 0', # Tous les dimanches à 2h du matin
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=['vacances', 'etl', 'postgis'],
) as dag:

    t_extract = PythonOperator(
        task_id='extract_data',
        python_callable=extract_datatourisme,
    )

    t_transform = PythonOperator(
        task_id='transform_data',
        python_callable=transform_datatourisme,
    )

    t_load = PythonOperator(
        task_id='load_data',
        python_callable=load_datatourisme,
    )

    t_extract >> t_transform >> t_load