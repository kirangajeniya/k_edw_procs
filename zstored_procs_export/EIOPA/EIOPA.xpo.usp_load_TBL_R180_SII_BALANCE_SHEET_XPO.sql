-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_BALANCE_SHEET_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_BALANCE_SHEET_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_BALANCE_SHEET_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          A005 ,
	          A018 ,
	          A020 ,
	          A028 ,
	          A029 ,
	          A064 ,
	          A073 ,
	          A078 ,
	          A079 ,
	          A081 ,
	          A082 ,
	          A094 ,
	          A107 ,
	          A108 ,
	          C007 ,
	          C013 ,
	          C150 ,
	          C200 ,
	          C254 ,
	          E100 ,
	          F001 ,
	          J301 ,
	          J302 ,
	          J303 ,
	          J304 ,
	          J305 ,
	          L078 ,
	          P019 ,
	          P021 ,
	          P032 ,
	          P040 ,
	          W013 ,
	          W151 ,
	          X100 ,
	          A013_fp ,
	          A074_fp ,
	          A034_fp ,
	          P014_fp ,
	          A077_fp ,
	          A080 ,
	          A106 ,
	          B029 ,
	          B100 ,
	          P013 ,
	          P041_fp ,
	          ECB001 ,
	          A255
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          '' , -- A005 - varchar(30)
	          0 , -- A018 - int
	          0 , -- A020 - int
	          0.0 , -- A028 - float
	          0.0 , -- A029 - float
	          0 , -- A064 - int
	          0 , -- A073 - int
	          GETDATE() , -- A078 - date
	          0 , -- A079 - int
	          0.0 , -- A081 - float
	          0.0 , -- A082 - float
	          0 , -- A094 - int
	          '' , -- A107 - varchar(100)
	          0 , -- A108 - int
	          0 , -- C007 - int
	          '' , -- C013 - varchar(4)
	          '' , -- C150 - varchar(4)
	          '' , -- C200 - varchar(100)
	          0 , -- C254 - int
	          0 , -- E100 - int
	          '' , -- F001 - varchar(20)
	          '' , -- J301 - varchar(254)
	          '' , -- J302 - varchar(254)
	          '' , -- J303 - varchar(254)
	          '' , -- J304 - varchar(254)
	          '' , -- J305 - varchar(254)
	          0 , -- L078 - int
	          '' , -- P019 - varchar(100)
	          0 , -- P021 - int
	          '' , -- P032 - varchar(100)
	          '' , -- P040 - varchar(52)
	          0 , -- W013 - int
	          0 , -- W151 - int
	          0 , -- X100 - int
	          '' , -- A013_fp - varchar(254)
	          '' , -- A074_fp - varchar(254)
	          '' , -- A034_fp - varchar(254)
	          '' , -- P014_fp - varchar(254)
	          '' , -- A077_fp - varchar(254)
	          '' , -- A080 - varchar(254)
	          '' , -- A106 - varchar(254)
	          '' , -- B029 - varchar(254)
	          '' , -- B100 - varchar(254)
	          '' , -- P013 - varchar(254)
	          '' , -- P041_fp - varchar(254)
	          '' , -- ECB001 - varchar(254)
	          ''  -- A255 - varchar(254)
	        )
