/*
===============================================================
專案名稱：Nashville 房地產數據清洗工程 (SQL Data Cleaning)
工具：MySQL
分析目標：將混亂的原始房產數據轉化為結構化、可直接分析的資料集。
核心技術：Self-Join, String Parsing (SUBSTRING, SUBSTRING_INDEX), 
          Window Functions (ROW_NUMBER), CTEs, Data Normalization
===============================================================
*/

-- ---------------------------------------------------------
-- 1. 標準化日期格式 (Standardize Date Format)
-- 目的：原始 SaleDate 包含不必要的時間資訊，將其統一轉換為 Date 格式以便後續時間序列分析。
-- ---------------------------------------------------------

SELECT SaleDateConverted, DATE(SaleDate) 
FROM PortfolioProject.NashvileHousing;

SET SQL_SAFE_UPDATES = 0; -- 暫時關閉安全模式以執行大規模更新

ALTER TABLE PortfolioProject.NashvileHousing 
ADD COLUMN SaleDateConverted Date;

UPDATE PortfolioProject.NashvileHousing 
SET SaleDateConverted = DATE(SaleDate);

SET SQL_SAFE_UPDATES = 1;


-- ---------------------------------------------------------
-- 2. 填充缺失的房產地址 (Populate Property Address Data)
-- 邏輯：利用 ParcelID 的唯一性。若同一個 ParcelID 有多筆紀錄，其中一筆缺失地址，
--      則透過 Self-Join 參考另一筆相同 ParcelID 的地址進行填充。
-- ---------------------------------------------------------

SELECT a.ParcelID, a.PropertyAddress, b.ParcelID, b.PropertyAddress, IFNULL(a.PropertyAddress,b.PropertyAddress)
FROM PortfolioProject.NashvileHousing a
JOIN PortfolioProject.NashvileHousing b
    ON a.ParcelID = b.ParcelID
    AND a.UniqueID <> b.UniqueID -- 確保不是與同一行進行 Join
WHERE a.PropertyAddress IS NULL;

-- 執行更新：將 NULL 地址替換為對應的有效地址
UPDATE PortfolioProject.NashvileHousing a
JOIN PortfolioProject.NashvileHousing b 
    ON a.ParcelID = b.ParcelID 
    AND a.UniqueID <> b.UniqueID
SET a.PropertyAddress = IFNULL(a.PropertyAddress, b.PropertyAddress)
WHERE a.PropertyAddress IS NULL;


-- ---------------------------------------------------------
-- 3. 地址拆解工程 (Breaking Out Address Into Individual Columns)
-- 目的：遵循資料庫正規化原則，將複合地址拆分為「地址、城市、州」，以利後續的地區性篩選。
-- ---------------------------------------------------------

-- A. 處理 PropertyAddress (使用 SUBSTRING 與 LOCATE)
SELECT 
    SUBSTRING(PropertyAddress, 1, LOCATE(',', PropertyAddress) - 1) as Address,
    SUBSTRING(PropertyAddress, LOCATE(',', PropertyAddress) + 1, LENGTH(PropertyAddress)) as City
FROM PortfolioProject.NashvileHousing;

SET SQL_SAFE_UPDATES = 0;

ALTER TABLE PortfolioProject.NashvileHousing ADD COLUMN PropertySplitAddress Nvarchar(255);
UPDATE PortfolioProject.NashvileHousing SET PropertySplitAddress = SUBSTRING(PropertyAddress, 1, LOCATE(',', PropertyAddress) - 1);

ALTER TABLE PortfolioProject.NashvileHousing ADD COLUMN PropertySplitCity Nvarchar(255);
UPDATE PortfolioProject.NashvileHousing SET PropertySplitCity = SUBSTRING(PropertyAddress, LOCATE(',', PropertyAddress) + 1, LENGTH(PropertyAddress));

-- B. 處理 OwnerAddress (使用 SUBSTRING_INDEX，邏輯更簡潔)
-- 說明：SUBSTRING_INDEX 在處理多個逗號分隔的字串時效率較高。
SELECT 
    SUBSTRING_INDEX(OwnerAddress, ',', 1) AS OwnerSplitAddress,
    SUBSTRING_INDEX(SUBSTRING_INDEX(OwnerAddress, ',', 2), ',', -1) AS OwnerSplitCity,
    SUBSTRING_INDEX(OwnerAddress, ',', -1) AS OwnerSplitState
FROM PortfolioProject.NashvileHousing;

ALTER TABLE PortfolioProject.NashvileHousing ADD COLUMN OwnerSplitAddress Nvarchar(255);
UPDATE PortfolioProject.NashvileHousing SET OwnerSplitAddress = SUBSTRING_INDEX(OwnerAddress, ',', 1);

ALTER TABLE PortfolioProject.NashvileHousing ADD COLUMN OwnerSplitCity Nvarchar(255);
UPDATE PortfolioProject.NashvileHousing SET OwnerSplitCity = SUBSTRING_INDEX(SUBSTRING_INDEX(OwnerAddress, ',', 2), ',', -1);

ALTER TABLE PortfolioProject.NashvileHousing ADD COLUMN OwnerSplitState Nvarchar(255);
UPDATE PortfolioProject.NashvileHousing SET OwnerSplitState = SUBSTRING_INDEX(OwnerAddress, ',', -1);

SET SQL_SAFE_UPDATES = 1;


-- ---------------------------------------------------------
-- 4. 統一布林值描述 (Change Y and N to Yes and No)
-- 目的：修復數據不一致問題。原始資料中混雜了 'Y'/'N' 與 'Yes'/'No'，將其標準化以利聚合計算。
-- ---------------------------------------------------------

UPDATE PortfolioProject.NashvileHousing
SET SoldAsVacant = CASE 
    WHEN SoldAsVacant = 'Y' THEN 'Yes'
    WHEN SoldAsVacant = 'N' THEN 'No'
    ELSE SoldAsVacant 
END;


-- ---------------------------------------------------------
-- 5. 移除重複數據 (Remove Duplicates)
-- 邏輯：使用 Window Function (ROW_NUMBER) 根據關鍵欄位（ParcelID, 地址, 日期, 價格等）進行分組。
--      若出現相同的組合，則分配序號 > 1，隨後將其刪除。
-- ---------------------------------------------------------

SET SQL_SAFE_UPDATES = 0;

-- 執行刪除：保留 row_num = 1 的唯一記錄，刪除其餘重複行
DELETE t1 FROM PortfolioProject.NashvileHousing t1
JOIN (
    SELECT UniqueID,
           ROW_NUMBER() OVER (
               PARTITION BY ParcelID, PropertyAddress, SaleDate, SalePrice, LegalReference 
               ORDER BY UniqueID
           ) as row_num
    FROM PortfolioProject.NashvileHousing
) t2 ON t1.UniqueID = t2.UniqueID
WHERE t2.row_num > 1;

SET SQL_SAFE_UPDATES = 1;


-- ---------------------------------------------------------
-- 6. 移除冗餘欄位 (Delete Unused Columns)
-- 目的：刪除已拆分或不再需要的原始欄位，減少資料表體積，優化查詢效能。
-- ---------------------------------------------------------

ALTER TABLE PortfolioProject.NashvileHousing 
DROP COLUMN OwnerAddress, 
DROP COLUMN TaxDistrict, 
DROP COLUMN PropertyAddress,
DROP COLUMN SaleDate;

-- 最終檢查結果
SELECT * FROM PortfolioProject.NashvileHousing;