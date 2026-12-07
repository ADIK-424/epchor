# Połączenie z bazą danych.
import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv

load_dotenv()  # szuka pliku .env i wczytuje zmienne z niego (na Vercelu zmienne są w ustawieniach projektu)

DATABASE_URL = os.environ["DATABASE_URL"]


def polacz():
    """Nowe połączenie z bazą danych"""
    # prepare_threshold=None - Neon w chmurze łączy przez pooler, który nie lubi "prepared statements"
    conn = psycopg.connect(DATABASE_URL, prepare_threshold=None)
    # strefa czasowa polska - inaczej now() w bazie daje godzinę UTC (o 1-2 h za wcześnie)
    conn.execute("SET TIME ZONE 'Europe/Warsaw'")
    return conn


def utworz_tabele():
    """Zakłada tabele z schema.sql, jeśli ich nie ma - w chmurze nie trzeba nic wgrywać ręcznie."""
    sql = (Path(__file__).parent / "schema.sql").read_text(encoding="utf-8")
    with polacz() as conn:
        conn.execute(sql)
