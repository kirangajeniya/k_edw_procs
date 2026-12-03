-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Monthly_Quarterly_Loss_Balance_Reports


--  sp_IBNR_Monthly_Quarterly_Loss_Balance_Reports '2024/06'
CREATE PROCEDURE dbo.sp_IBNR_Monthly_Quarterly_Loss_Balance_Reports
	@Period VARCHAR(7)

AS
/*****************************************************************************
**		Name:	dbo.sp_IBNR_Monthly_Quarterly_Loss_Balance_Reports
**
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		10/28/2024	Infosys			Initial version 

**********************************************************************************/
BEGIN

   SET NOCOUNT ON
--DECLARE 	@Period VARCHAR(7) = '2024/09';

DECLARE @PERIOD_ITD VARCHAR(7) = REPLACE(@Period,'/','0') 

PRINT 'sp_AsiaPac_Losses START'
EXEC IBNR.dbo.sp_AsiaPac_Losses @Period;
PRINT 'sp_AsiaPac_Losses END'

PRINT 'sp_IBNR_ITD_Incurred_Build START'
EXEC IBNR.dbo.sp_IBNR_ITD_Incurred_Build @Period;
PRINT 'sp_IBNR_ITD_Incurred_Build END'

PRINT 'sp_IBNR_ITD_Incurred_Build_LloydsDirect  START'
EXEC IBNR.dbo.sp_IBNR_ITD_Incurred_Build_LloydsDirect @PERIOD_ITD, @PERIOD_ITD;
PRINT 'sp_IBNR_ITD_Incurred_Build_LloydsDirect END'

END