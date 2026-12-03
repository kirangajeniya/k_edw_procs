-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: spAuditReport

CREATE PROC dbo.spAuditReport
	@PremiumOffsetAmount MONEY =0,
	@CededPremiumOffsetAmount MONEY =0,
	@BrokerageOffsetAmount MONEY=0
	-- Amounts that are temporarily assigned as an offset for erroneous Genius transactions.
AS

-- Direct Underwriting Amounts
DECLARE @EDW_Premium MONEY
DECLARE @EDW_CededPremium MONEY
DECLARE @EDW_Brokerage MONEY
DECLARE @EDW_CededBrokerage MONEY
DECLARE @EDW_Commission MONEY
DECLARE @EDW_CededCommission MONEY

SELECT
	@EDW_Premium=SUM(PREMIUMUSD),
	@EDW_CededPremium=SUM(CEDEDPREMIUMUSD),
	@EDW_Brokerage=SUM(BROKERAGEUSD),
	@EDW_CededBrokerage=SUM(CEDED_BROKERAGE_USD),
	@EDW_Commission=SUM(COMMISSIONUSD),
	@EDW_CededCommission=SUM(CEDED_COMMISSION_USD)
FROM 
	WHSUSR.RS_DIRECT_UNDERWRITING

DECLARE @GNS_Premium MONEY
DECLARE @GNS_CededPremium MONEY
DECLARE @GNS_Brokerage MONEY
DECLARE @GNS_CededBrokerage MONEY
DECLARE @GNS_Commission MONEY
DECLARE @GNS_CededCommission MONEY

SELECT 
	@GNS_Premium=SUM(CASE WHEN E3E4CD=0 AND ICRUREP.IAPRFG='Y' THEN E3E3A2 ELSE 0 END),
	@GNS_CededPremium=SUM(CASE WHEN E3E4CD<>0 AND ICRUREP.IAPRFG='Y' THEN E3E3A2 ELSE 0 END),
	@GNS_Brokerage=SUM(CASE WHEN E3E4CD=0 AND IAAMCD='BRK' THEN E3E3A2 ELSE 0 END),
	@GNS_CededBrokerage=SUM(CASE WHEN E3E4CD<>0 AND IAAMCD='BRK' THEN E3E3A2 ELSE 0 END),
	@GNS_Commission=SUM(CASE WHEN E3E4CD=0 AND IAAMCD='COM' THEN E3E3A2 ELSE 0 END),
	@GNS_CededCommission=SUM(CASE WHEN E3E4CD<>0 AND IAAMCD='COM' THEN E3E3A2 ELSE 0 END)
FROM         SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1 INNER JOIN
                      SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0 INNER JOIN
                      SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD RIGHT OUTER JOIN
                      SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP RIGHT OUTER JOIN
                      SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD AND 
                      ZSE2.E2E0CD = ZSE3.E3E0CD LEFT OUTER JOIN
                      SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD AND ZSE3.E3E2CD = ZSE4.E4E2CD AND ZSE3.E3E0CD = ZSE4.E4E0CD
WHERE     
ZSE3.E3E3F1 <> N'2'
-- End Underwriting section


-- Begin Claims section
DECLARE @EDW_GrossLossALAEPaid MONEY
DECLARE @EDW_CededLossALAEPaid MONEY
DECLARE @EDW_GrossLossALAEReserves MONEY
DECLARE @EDW_CededLossALAEReserves MONEY

SELECT
	@EDW_GrossLossALAEPaid=SUM(CLM_PD_USD),
	@EDW_CededLossALAEPaid=SUM(CLM_PD_RI_USD),
	@EDW_GrossLossALAEReserves=SUM(CLM_RES_USD),
	@EDW_CededLossALAEReserves=SUM(CLM_RES_RI_USD)
FROM 
	WHSUSR.RS_DIRECT_CLAIM

DECLARE @GNS_GrossLossALAEPaid MONEY
DECLARE @GNS_CededLossALAEPaid MONEY
DECLARE @GNS_GrossLossALAEReserves MONEY
DECLARE @GNS_CededLossALAEReserves MONEY

SELECT
	@GNS_GrossLossALAEPaid=SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='1' THEN ZKG3.G3F8TB ELSE 0 END),
	@GNS_CededLossALAEPaid=SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='1' THEN ZKG3.G3F8TB ELSE 0 END),
/*CLM_RES_USD*/	
	@GNS_GrossLossALAEReserves=SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 NOT IN ('3','5') AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' THEN ZKG3.G3F8MB ELSE 0 END),
	@GNS_CededLossALAEReserves=SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 NOT IN ('3','5') AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' AND G3E3F1<>'2' THEN ZKG3.G3F8MB ELSE 0 END)
FROM
	SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries ZKT7 INNER JOIN
	SRC_GENIUS_DB.dbo.ZKT8DF00_User ZKT8 ON ZKT7.T7T8ID = ZKT8.T8T8ID RIGHT OUTER JOIN
	SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 ON ZKT7.T7FANO = ZKG3.G3FANO AND ZKT7.T7FBCD = ZKG3.G3FBCD AND ZKT7.T7F3CD = ZKG3.G3F3CD RIGHT OUTER JOIN
	SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 ON ZKG3.G3FANO = ZKG0.G0FANO AND ZKG3.G3FBCD = ZKG0.G0FBCD AND ZKG3.G3F3CD = ZKG0.G0F3CD LEFT OUTER JOIN
	SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKG0.G0FANO = ZKFB.FBFANO AND ZKG0.G0FBCD = ZKFB.FBFBCD

-- End Claims Section
DECLARE @AuditStatus VARCHAR(20)
DECLARE @DiffPremium MONEY
DECLARE @DiffCededPremium MONEY
DECLARE @DiffBrokerage MONEY
DECLARE @DiffCededBrokerage MONEY
DECLARE @DiffCommission MONEY
DECLARE @DiffCededCommission MONEY

DECLARE @DiffGrossLossALAEPaid MONEY
DECLARE @DiffCededLossALAEPaid MONEY
DECLARE @DiffGrossLossALAEReserves MONEY
DECLARE @DiffCededLossALAEReserves MONEY

SET @AuditStatus='Passed'

SELECT @DiffPremium=(@EDW_Premium-@GNS_Premium)-@PremiumOffsetAmount, @AuditStatus=CASE WHEN (@EDW_Premium-@GNS_Premium)-@PremiumOffsetAmount <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCededPremium=(@EDW_CededPremium-@GNS_CededPremium)-@CededPremiumOffsetAmount, @AuditStatus=CASE WHEN (@EDW_CededPremium-@GNS_CededPremium)-@CededPremiumOffsetAmount <> 0 THEN 'Failed'  ELSE @AuditStatus END
SELECT @DiffBrokerage=@EDW_Brokerage-@GNS_Brokerage - @BrokerageOffsetAmount, @AuditStatus=CASE WHEN (@EDW_Brokerage-@GNS_Brokerage)-@BrokerageOffsetAmount <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCededBrokerage=@EDW_CededBrokerage-@GNS_CededBrokerage, @AuditStatus=CASE WHEN @EDW_CededBrokerage-@GNS_CededBrokerage <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCommission=@EDW_Commission-@GNS_Commission, @AuditStatus=CASE WHEN @EDW_Commission-@GNS_Commission <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCededCommission=@EDW_CededCommission-@GNS_CededCommission,@AuditStatus=CASE WHEN @EDW_CededCommission-@GNS_CededCommission <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffGrossLossALAEPaid=@EDW_GrossLossALAEPaid+@GNS_GrossLossALAEPaid, @AuditStatus=CASE WHEN @EDW_GrossLossALAEPaid+@GNS_GrossLossALAEPaid <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCededLossALAEPaid=@EDW_CededLossALAEPaid+@GNS_CededLossALAEPaid, @AuditStatus=CASE WHEN @EDW_CededLossALAEPaid+@GNS_CededLossALAEPaid <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffGrossLossALAEReserves=@EDW_GrossLossALAEReserves+@GNS_GrossLossALAEReserves, @AuditStatus=CASE WHEN @EDW_GrossLossALAEReserves+@GNS_GrossLossALAEReserves <> 0 THEN 'Failed' ELSE @AuditStatus END
SELECT @DiffCededLossALAEReserves=@EDW_CededLossALAEReserves+@GNS_CededLossALAEReserves, @AuditStatus=CASE WHEN @EDW_CededLossALAEReserves+@GNS_CededLossALAEReserves <> 0 THEN 'Failed' ELSE @AuditStatus END

INSERT INTO 
	EDW_PREPROD.dbo.Audit
		(
		AuditDate, 
		AuditStatus, 
		EDW_Premium,GNS_Premium,DiffPremium, 
		EDW_CededPremium,GNS_CededPremium,DiffCededPremium, 
		EDW_Brokerage,GNS_Brokerage,DiffBrokerage, 
		EDW_CededBrokerage,GNS_CededBrokerage,DiffCededBrokerage, 
		EDW_Commission,GNS_Commission,DiffCommission, 
		EDW_CededCommission,GNS_CededCommission,DiffCededCommission, 
		EDW_GrossLossALAEPaid, GNS_GrossLossALAEPaid, DiffGrossLossALAEPaid, 
		EDW_CededLossALAEPaid, GNS_CededLossALAEPaid, DiffCededLossALAEPaid, 
		EDW_GrossLossALAEReserves, GNS_GrossLossALAEReserves, DiffGrossLossALAEReserves, 
		EDW_CededLossALAEReserves, GNS_CededLossALAEReserves, DiffCededLossALAEReserves
		)
	SELECT
		GETDATE(), 
		@AuditStatus, 
		@EDW_Premium,@GNS_Premium,@DiffPremium, 
		@EDW_CededPremium,@GNS_CededPremium,@DiffCededPremium, 
		@EDW_Brokerage,@GNS_Brokerage,@DiffBrokerage, 
		@EDW_CededBrokerage,@GNS_CededBrokerage,@DiffCededBrokerage, 
		@EDW_Commission,@GNS_Commission,@DiffCommission, 
		@EDW_CededCommission,@GNS_CededCommission,@DiffCededCommission, 
		@EDW_GrossLossALAEPaid, @GNS_GrossLossALAEPaid, @DiffGrossLossALAEPaid, 
		@EDW_CededLossALAEPaid, @GNS_CededLossALAEPaid, @DiffCededLossALAEPaid, 
		@EDW_GrossLossALAEReserves, @GNS_GrossLossALAEReserves, @DiffGrossLossALAEReserves, 
		@EDW_CededLossALAEReserves, @GNS_CededLossALAEReserves, @DiffCededLossALAEReserves

