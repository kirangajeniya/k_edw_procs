-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_extract_TBL_R180_SII_OWN_FUNDS_XPO


CREATE PROCEDURE xpo.usp_extract_TBL_R180_SII_OWN_FUNDS_XPO (
	@awVersion INT,
	@awQuarter INT,
	@awYear INT
)
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	DECLARE @i960 XML
	DECLARE @i960A XML
	DECLARE @xmlOutput XML

	SET @i960 = (SELECT C013,C150,W013,C200,E100,F001,J301,J302,J303,J304,J305,O085,O103,O254,X100
				FROM xpo.TBL_R180_SII_OWN_FUNDS_XPO
				WHERE AW_YEAR = @awYear
				AND AW_QUARTER = @awQuarter
				AND AW_VERSION = @awVersion
				FOR XML RAW('Recs_type_i960'))
	
	SET @i960A = (SELECT C007,C200,F001,J301,J302,J303,J304,J305,O001,O002,O003,O004,O010
				FROM xpo.TBL_R180_SII_OWN_FUNDS_XPO
				WHERE AW_YEAR = @awYear
				AND AW_QUARTER = @awQuarter
				AND AW_VERSION = @awVersion
				FOR XML RAW('Recs_type_i960a'))

	SET @xmlOutput = (SELECT @i960 AS "*", @i960A AS "*" FOR XML PATH(''));
	
	SELECT @xmlOutput
