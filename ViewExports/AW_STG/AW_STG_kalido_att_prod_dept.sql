
CREATE VIEW kalido.att_prod_dept
AS

    SELECT  DISTINCT ProductDepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductDepartmentName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PRODUCTGROUP
    where   ProductDepartmentName not in ('MARINE FINE ART AND SPECIE','WHOLE TURNOVER','AEROSPACE','GENERAL AVIATION','ONSHORE CONSTRUCTION')

	UNION 

	SELECT  DISTINCT ProductDepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductDepartmentName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.PRODUCTGROUP

	UNION

	SELECT  DISTINCT ProductDepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductDepartmentName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.PRODUCTGROUP
	
	UNION

-- 15/05/2018 Dragon Data - Chris M

	SELECT  DISTINCT DepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            DepartmentName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.Department 

-- Vault
	UNION
	SELECT  DISTINCT ProductDepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductDepartmentName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.PRODUCTGROUP

-- Vladimir Savchuk - 2022-22-09 - added for Openbox 
  UNION
  SELECT 
    be_cd,
    be_name
  FROM
    (
		SELECT DISTINCT ProductDepartmentCode as be_cd, ProductDepartmentName as be_name FROM EDW_Staging.openbox.ProductGroup
		UNION
		SELECT department_code as be_cd, department_name as be_name FROM Insight.mapping.departments WHERE source_key = 1
		AND department_code NOT IN (SELECT DISTINCT ProductDepartmentCode FROM EDW_Staging.openbox.ProductGroup)
	) SRC
  WHERE be_cd NOT IN (SELECT ProductDepartmentCode FROM edw_staging.genius.PRODUCTGROUP) -- This avoids unecessary Uppercasing in common dimensions

  UNION 
  SELECT  DISTINCT ProductDepartmentCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductDepartmentName COLLATE DATABASE_DEFAULT AS be_name
  FROM EDW_Staging.dbo.STG_CBE_ProductGroup
   WHERE ProductDepartmentCode NOT IN (SELECT ProductDepartmentCode FROM edw_staging.genius.PRODUCTGROUP) -- This avoids unecessary Uppercasing in common dimensions

