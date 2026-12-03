-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_COUNTRY_COVER_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_COUNTRY_COVER_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_COUNTRY_COVER_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          C007 ,
	          C010 ,
	          C013 ,
	          C150 ,
	          C200 ,
	          E100 ,
	          F001 ,
	          J301 ,
	          J302 ,
	          J303 ,
	          J304 ,
	          J305 ,
	          Q001 ,
	          Q004 ,
	          Q007 ,
	          Q254 ,
	          W151 ,
	          X100 ,
	          Q002 ,
	          Q003 ,
	          Q011
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          0 , -- C007 - int
	          '' , -- C010 - varchar(2)
	          '' , -- C013 - varchar(4)
	          '' , -- C150 - varchar(4)
	          '' , -- C200 - varchar(100)
	          0 , -- E100 - int
	          '' , -- F001 - varchar(20)
	          '' , -- J301 - varchar(254)
	          '' , -- J302 - varchar(254)
	          '' , -- J303 - varchar(254)
	          '' , -- J304 - varchar(254)
	          '' , -- J305 - varchar(254)
	          0.0 , -- Q001 - float
	          0.0 , -- Q004 - float
	          0.0 , -- Q007 - float
	          0 , -- Q254 - int
	          0 , -- W151 - int
	          0 , -- X100 - int
	          '' , -- Q002 - varchar(254)
	          '' , -- Q003 - varchar(254)
	          ''  -- Q011 - varchar(254)
	        )
