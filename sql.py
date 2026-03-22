import pandas as pd
from sqlalchemy import create_engine

engine = create_engine('mysql+pymysql://root:kapa0910@localhost:3306/PortfolioProject')

def process_and_import(file_name, table_name):
    df = pd.read_excel(file_name)
    df.columns = df.columns.str.strip()
    
    print(f"正在處理 {file_name}，共 {len(df)} 筆資料...")
    df.to_sql(table_name, con=engine, if_exists='replace', index=False)
    print(f"成功匯入至資料表: {table_name}")

process_and_import('Nashvile_Housing.xlsx', 'NashvileHousing')