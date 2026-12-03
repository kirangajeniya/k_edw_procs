-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_TECHNICAL_PROVISIONS_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_TECHNICAL_PROVISIONS_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_TECHNICAL_PROVISIONS_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          B005 ,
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
	          L060 ,
	          L063 ,
	          L074 ,
	          L077 ,
	          L254 ,
	          W151 ,
	          X100 ,
	          L062_fp ,
	          L095 ,
	          L099 ,
	          L100 ,
	          L101 ,
	          L102
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          0.0 , -- B005 - float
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
	          0 , -- L060 - int
	          0.0 , -- L063 - float
	          0.0 , -- L074 - float
	          0 , -- L077 - int
	          0 , -- L254 - int
	          0 , -- W151 - int
	          0 , -- X100 - int
	          '' , -- L062_fp - varchar(254)
	          '' , -- L095 - varchar(254)
	          '' , -- L099 - varchar(254)
	          '' , -- L100 - varchar(254)
	          '' , -- L101 - varchar(254)
	          ''  -- L102 - varchar(254)
	        )
