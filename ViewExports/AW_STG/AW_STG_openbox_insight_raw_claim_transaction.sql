
CREATE  VIEW openbox_insight.raw_claim_transaction
AS

/**********************************************************************************
**		Name:	openbox_insight.raw_claim_transaction
**		Desc:	Used as the source for the lloyds claim transaction etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		04/12/2012		Jeff Devine		Massive Refactor 
**      05/02/2012      Jeff Devine     Added more columns for reporting
**		
**********************************************************************************/


SELECT 
	cm.lClaimMovementKey,
	cm.lClaimKey,
	cm.lAccountPeriodKey,
	cm.dtMovementDate,
	cm.nSequence,
	cm.lTransactionTypeKey,
	cm.lPayeeContactKey,
	cm.lPayeeRoleKey,
    cm.lPaymentTypeKey,
    cm.lTypeOfReserveQualifierKey,
	cm.lSettCcyKey,
	cm.lPaidCcyOrigKey,
	cm.lReserveCcyOrigKey,
	cm.lReserveCcySettKey,
	cm.dSettROE,
    cm.dPaidROEOrig, -- exchange rate for USD conversion
    cm.dReserveROEOrig, 
    cm.dTotalReserveMovementSettShare, -- reserve_in_settlement_currency
	cm.dPaymentSettShare, -- paid_in_settlement_currency
	--cm.position_USD, 
	--cm.movement_USD,
	cm.dTotalReserveMovementOrigShare, -- reserve_in_original_currency
    cm.dPaymentOrigShare, -- paid_in_original_currency
    --cm.position_original,
    --cm.movement_original,
    cm.lEventKey,
	cm.sMovementReference,
    src.source_key
FROM   
    AW_SRC.openbox_insight.ClaimMovement cm
    CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'openbox') src 



