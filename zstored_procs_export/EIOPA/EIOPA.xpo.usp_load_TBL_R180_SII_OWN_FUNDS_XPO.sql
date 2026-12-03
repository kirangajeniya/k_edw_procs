-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_OWN_FUNDS_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_OWN_FUNDS_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_OWN_FUNDS_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          C007 ,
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
	          O001 ,
	          O002 ,
	          O003 ,
	          O004 ,
	          O010 ,
	          O085 ,
	          O103 ,
	          O254 ,
	          W013 ,
	          X100
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          0 , -- C007 - int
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
	          0.0 , -- O001 - float
	          0.0 , -- O002 - float
	          0.0 , -- O003 - float
	          0.0 , -- O004 - float
	          0.0 , -- O010 - float
	          0 , -- O085 - int
	          0 , -- O103 - int
	          0 , -- O254 - int
	          0 , -- W013 - int
	          0  -- X100 - int
	        )
