-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: producer_report_index


CREATE PROC producer_report_index     

AS
BEGIN

CREATE NONCLUSTERED INDEX DROP_ME_1
ON [dbo].[MAP_POLICY_DIRECT] ([BRKRGRP_CD])
INCLUDE ([BE_ID],[PLCY_SECT_DET],[COV],[PLCY_LOB_CD],[PLCY_PROD_GRP_NAME],[PLCY_PROD_DEPT_NAME])

CREATE NONCLUSTERED INDEX DROP_ME_1
ON [dbo].[LOOKUP_PRODUCER_EARNINGS] ([Broker Group Code],[AccountingPeriodCutOffLDOM])
INCLUDE ([Revised Product Department Name],[Product Group Name],[Branch Group],[Earned Premium (USD)],[AcctPeriodCutOffYear],[AcctPeriodCutOffMonth])

CREATE NONCLUSTERED INDEX DROP_ME_1
ON [dbo].[LOOKUP_PRODUCER_CLAIMS] ([Broker Group Code],[ClmAccidentDateLDOM],[ClmReportDateLDOM])
INCLUDE ([Revised Product Department Name],[Product Group Name],[Branch Group])

CREATE NONCLUSTERED INDEX DROP_ME_2
ON [dbo].[MAP_POLICY_DIRECT] ([BRKRGRP_CD],[INCEPT__1],[EXP__1],[PLCY_PROD_DEPT_NAME])
INCLUDE ([BE_ID],[ASSRD_NAME],[PLCY_SECT_DET],[COV])

CREATE NONCLUSTERED INDEX DROP_ME_1
ON [WHSUSR].[RS_DIRECT_CLAIM] ([CLM_SECT_OID])
INCLUDE ([REPORTING_DAY__OID],[AUTH_STATUS_OID],[CLM_PD_USD],[CLM_RES_USD])

CREATE NONCLUSTERED INDEX DROP_ME_3
ON [dbo].[MAP_POLICY_DIRECT] ([BRKRGRP_CD])
INCLUDE ([BE_ID],[BRCH_GRP_NAME],[PLCY_SECT_DET],[COV],[BRANCH_NAME],[PLCY_LOB_CD],[PLCY_PROD_GRP_NAME],[PLCY_PROD_DEPT_NAME])
	
END

