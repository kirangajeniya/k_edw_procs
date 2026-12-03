-- Database: EIOPA
-- Schema: stg
-- Procedure: spImpPrudenceMarginInReserves


CREATE PROCEDURE [stg].[spImpPrudenceMarginInReserves]
(
	-- Add the parameters for the stored procedure here
	@ImportTable [stg].[dtPrudenceMarginInReserves] READONLY
)
AS
	/*****************************************************************************
	**		Name:	[amlg].[spImp*]
	**		Desc:	This proc imports data from files uploaded to the App
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2021-03-24	Colin Daley			Initial version
	******************************************************************************/
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from interfering with SELECT statements
	SET NOCOUNT ON;

	INSERT INTO [stg].[PrudenceMarginInReserves]
	SELECT * FROM @ImportTable 
	
END
