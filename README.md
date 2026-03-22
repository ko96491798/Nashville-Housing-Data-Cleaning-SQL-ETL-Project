📌 專案概述
本專案專注於將混亂的 Nashville 房產原始數據轉化為可供分析的結構化資料集。
透過 SQL 進行大規範的數據清理，解決了地址格式不一、重複記錄、日期格式混亂以及布林值不統一等現實世界中常見的數據品質問題。

🛠 使用工具
資料庫管理系統：SQL Server (T-SQL) / MySQL

核心技術：Window Functions (ROW_NUMBER), CTEs, String Parsing, Data Normalization

🚀 清洗實作重點
日期格式標準化：將原始的日期字串轉換為標準日期型別。

缺失地址填充：透過 JOIN 同一資料表，利用相同的 ParcelID 來填充缺失的 PropertyAddress。

字串拆解工程：

利用 SUBSTRING 處理 PropertyAddress。

利用 PARSENAME 優化 OwnerAddress 的三段式拆解（地址、市、州）。

布林值統一：使用 CASE WHEN 語句將 'Y'/'N' 映射為更易理解的 'Yes'/'No'。

刪除重複項：建立 CTE 並根據 ParcelID, PropertyAddress, SaleDate 等多欄位進行唯一性校驗，刪除冗餘行。

💡 實踐價值
清洗後的數據集在筆數上減少了重複干擾，在欄位定義上更加明確（如拆分後的地址），極大地提升了後續進行房價預測或市場分析的準確性。