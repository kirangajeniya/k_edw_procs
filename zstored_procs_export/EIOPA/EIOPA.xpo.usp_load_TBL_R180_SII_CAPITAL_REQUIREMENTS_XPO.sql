-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_CAPITAL_REQUIREMENTS_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_CAPITAL_REQUIREMENTS_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_CAPITAL_REQUIREMENTS_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          A005 ,
	          C007 ,
	          C013 ,
	          C150 ,
	          C200 ,
	          D001 ,
	          D002 ,
	          D003 ,
	          E100 ,
	          F001 ,
	          J301 ,
	          J302 ,
	          J303 ,
	          J304 ,
	          J305 ,
	          U101 ,
	          U103 ,
	          U105 ,
	          U106 ,
	          U107 ,
	          U112 ,
	          U113 ,
	          U114 ,
	          U120 ,
	          U123 ,
	          U132 ,
	          U133 ,
	          U134 ,
	          U135 ,
	          U200 ,
	          U254 ,
	          X100 ,
	          A009 ,
	          RT924_ID ,
	          U004 ,
	          U012 ,
	          U013 ,
	          U014 ,
	          U015 ,
	          U016 ,
	          U017 ,
	          U019 ,
	          U020 ,
	          U021 ,
	          U025 ,
	          U099 ,
	          U100_fp ,
	          U102 ,
	          U104 ,
	          U116 ,
	          U117 ,
	          U240
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          '' , -- A005 - varchar(30)
	          0 , -- C007 - int
	          '' , -- C013 - varchar(4)
	          '' , -- C150 - varchar(4)
	          '' , -- C200 - varchar(100)
	          0 , -- D001 - int
	          0.0 , -- D002 - float
	          0 , -- D003 - int
	          0 , -- E100 - int
	          '' , -- F001 - varchar(20)
	          '' , -- J301 - varchar(254)
	          '' , -- J302 - varchar(254)
	          '' , -- J303 - varchar(254)
	          '' , -- J304 - varchar(254)
	          '' , -- J305 - varchar(254)
	          '' , -- U101 - varchar(200)
	          0.0 , -- U103 - float
	          0.0 , -- U105 - float
	          0.0 , -- U106 - float
	          0.0 , -- U107 - float
	          0 , -- U112 - int
	          0 , -- U113 - int
	          0.0 , -- U114 - float
	          0 , -- U120 - int
	          0.0 , -- U123 - float
	          0.0 , -- U132 - float
	          0.0 , -- U133 - float
	          0.0 , -- U134 - float
	          0.0 , -- U135 - float
	          0.0 , -- U200 - float
	          0 , -- U254 - int
	          0 , -- X100 - int
	          '' , -- A009 - varchar(254)
	          '' , -- RT924_ID - varchar(254)
	          '' , -- U004 - varchar(254)
	          '' , -- U012 - varchar(254)
	          '' , -- U013 - varchar(254)
	          '' , -- U014 - varchar(254)
	          '' , -- U015 - varchar(254)
	          '' , -- U016 - varchar(254)
	          '' , -- U017 - varchar(254)
	          '' , -- U019 - varchar(254)
	          '' , -- U020 - varchar(254)
	          '' , -- U021 - varchar(254)
	          '' , -- U025 - varchar(254)
	          '' , -- U099 - varchar(254)
	          '' , -- U100_fp - varchar(254)
	          '' , -- U102 - varchar(254)
	          '' , -- U104 - varchar(254)
	          '' , -- U116 - varchar(254)
	          '' , -- U117 - varchar(254)
	          ''  -- U240 - varchar(254)
	        )
