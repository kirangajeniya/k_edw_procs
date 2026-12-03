-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_Load_Pooling_v6



CREATE  PROCEDURE  [dbo].[usp_Insert_Subledger_Load_Pooling_v6]
		@Period Varchar(07) 
AS				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_Load_Pooling_v6]  for a given periods
**     Desc:    Inserts to the dbo SubLedger_v6 table 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: [dbo].[SubLedger_V6],[admin].[AccountingTreatment_V6],[admin].[AccountingTreatmentControl_V6],
               [admin].[AccountingTreatmentCustomizations_V6],[admin].[AccountingTreatmentPooling_V6],[dbo].[SubLedger_V6_Sign]
**  
**      100055 	Premium Booking Pooling - Pools from Treatment 100001
**      100056 	Unearned Premium Pooling - Pools from Treatment 100002
**		100057 	Premium Tax Pooling - Pools from Treatment 100003
**		100058 	Premium Comm Pooling
**		100059 	DAC Pooling - Pools from Treatment 100006.
**		100106 	Case Reserves Pooling - Pools from Treatment 100009
**		100110 	Losses- Pooling - Pools from Treatment 100005.
**		100130 	Ced UEPR Pooling
**		100131 	Ced DAC Pooling - Pools from Treatment 
**		100137 	Ceded Losses Paid Pl
**		100138 	Ceded Losses LAE Pl
**		100139 	Ceded Reserves OSLR Pl
**		100140 	Ceded Reserves LAE Pl
**		100153 	Ded Pd Loss PL
**		100154 	Ded Pd Loss ZSTAT PL
**		100155 	Ded Pd Loss LAE
**		100156 	Ded Pd Loss LAE ZSTAT
**		100237 	Losses LAE Pooling
**		100238 	Ded Pd LAE ZSTAT
**		100239 	Ded Pd IND ZSTAT
**		100240 	ALAE DED REC
**		100241 	DED REC LOSS


** 
** **     

**********************************************************************************/

	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
Begin Try 

	BEGIN TRANSACTION

	----------------------------------------  Insert 100059 DAC Pooling, 100056 Unearned Premium Pooling , 100057 	Premium Tax Pooling, 100128 Ced Premium Pooling
 -----------------------------------------

INSERT INTO DBO.SUBLEDGER_V6 (ACCOUNTINGTREATMENTID,  PERIOD,     ACCOUNTCODE,      TRANSACTIONREFERENCE,   TRANSACTIONDATE,  AMOUNT,     DEBITCREDIT,      CONVERSIONCODE,      
CONVERSIONRATE,   OTHERAMOUNT,      JOURNALTYPE,      JOURNALSOURCE,    DESCRIPTION,      LEGALENTITY,[L_01] ,    [L_02],     [L_03],     
[L_04],[L_05],    [L_06],     [L_07],[L_08],    [L_09],     [L_10],     SUBJECTTOPOOLING,      DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4])

SELECT AT2.ACCOUNTINGTREATMENTID, 
S.PERIOD,   
CONT.ACCOUNTCODE, 
CUST.TRANSACTIONREFERENCE, 
S.TRANSACTIONDATE,      

(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) AS AMOUNT,
CASE WHEN AMOUNT > 0 THEN 'D' ELSE 'C' END AS DEBITCREDIT,
S.CONVERSIONCODE,
S.CONVERSIONRATE, 
(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) AS OTHERAMOUNT,
CUST.JOURNALTYPE, 
CUST.JOURNALSOURCE,
CUST.[DESCRIPTION],
S.LEGALENTITY,
P.LEGALENTITY,
S.[L_02],
S.[L_03],   
S.[L_04],
S.[L_05],
S.[L_06],
S.[L_07],
S.[L_08],
S.[L_09],
S.[L_10], 
0 AS SUBJECTTOPOOLING,
S.DUEDATE,
S.SOURCESYSTEM,
S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY

WHERE PERIOD = @PERIOD AND AT2.ACCOUNTINGTREATMENTID  IN (100059,100056,100057,100128,100130,100140,100106)
AND SUBJECTTOPOOLING = 1 
AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS','CLAIM RESERVES') 
AND S.[L_01] = 'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL
AND FREQUENCY = 3--2

----------------------------------------  Insert 100058 Premium Comm Pooling-----------------------------------------

INSERT INTO DBO.SUBLEDGER_V6 (ACCOUNTINGTREATMENTID,  PERIOD,     ACCOUNTCODE,      TRANSACTIONREFERENCE,   TRANSACTIONDATE,  AMOUNT,     DEBITCREDIT,      CONVERSIONCODE,      
CONVERSIONRATE,   OTHERAMOUNT,      JOURNALTYPE,      JOURNALSOURCE,    DESCRIPTION,      LEGALENTITY,[L_01] ,    [L_02],     [L_03],     
[L_04],[L_05],    [L_06],     [L_07],[L_08],    [L_09],     [L_10],     SUBJECTTOPOOLING,      DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4])

SELECT AT2.ACCOUNTINGTREATMENTID,
S.PERIOD,
CONT.ACCOUNTCODE, 
CUST.TRANSACTIONREFERENCE,
S.TRANSACTIONDATE,     
CAST(AMOUNT * .90000 AS DECIMAL(15,3)) AS AMOUNT,
CASE WHEN AMOUNT > 0 THEN 'D' ELSE 'C' END AS DEBITCREDIT,
S.CONVERSIONCODE, 
S.CONVERSIONRATE, 
CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) AS OTHERAMOUNT,
 
CUST.JOURNALTYPE, 
CUST.JOURNALSOURCE,
CUST.[DESCRIPTION],
S.LEGALENTITY, 
P.LEGALENTITY ,
S.[L_02],   S.[L_03],   
S.[L_04],   S.[L_05],   S.[L_06],   S.[L_07],   S.[L_08],   S.[L_09],   S.[L_10],   0 AS SUBJECTTOPOOLING, S.DUEDATE,S.SOURCESYSTEM,S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
AND S.ACCOUNTINGTREATMENTID = P.[ACCOUNTINGTREATMENTIDSOURCE]
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY
WHERE PERIOD = @PERIOD
AND SUBJECTTOPOOLING = 1 AND AT2.ACCOUNTINGTREATMENTID = 100058
AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS','CLAIM RESERVES') 
AND S.[L_01] = 'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL
AND FREQUENCY = 3--2

--           


	----------------------------------------  Insert 100110 Losses- Pooling -----------------------------------------

INSERT INTO DBO.SUBLEDGER_V6 
(ACCOUNTINGTREATMENTID,
PERIOD,	
ACCOUNTCODE,
TRANSACTIONREFERENCE,
TRANSACTIONDATE,
AMOUNT,	
DEBITCREDIT,
CONVERSIONCODE,	
CONVERSIONRATE,	OTHERAMOUNT,	JOURNALTYPE,	JOURNALSOURCE,	DESCRIPTION,	LEGALENTITY,	
[L_01] ,    [L_02],     [L_03], [L_04], [L_05],[L_06],[L_07],[L_08],
[L_09],     [L_10],     SUBJECTTOPOOLING,  
DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
)

SELECT AT2.ACCOUNTINGTREATMENTID,
S.PERIOD,	
CONT.ACCOUNTCODE, 
S.TRANSACTIONREFERENCE,	
S.TRANSACTIONDATE,	
(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) * CONT.MULTIPLIER AS AMOUNT, 
CONT.CREDITDEBIT, 
S.CONVERSIONCODE,	S.CONVERSIONRATE,	
(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) * CONT.MULTIPLIER AS OTHERAMOUNT,
S.JOURNALTYPE,	CUST.JOURNALSOURCE,	S.[DESCRIPTION],S.LEGALENTITY,	
P.LEGALENTITY,S.[L_02],   S.[L_03],
S.[L_04],   S.[L_05],   S.[L_06],   S.[L_07],   S.[L_08],   S.[L_09],   S.[L_10],   0 AS SUBJECTTOPOOLING, S.DUEDATE,S.SOURCESYSTEM,S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]

FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
AND S.ACCOUNTINGTREATMENTID = P.[ACCOUNTINGTREATMENTIDSOURCE]
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY

WHERE PERIOD = @PERIOD AND AT2.ACCOUNTINGTREATMENTID = 100110
AND SUBJECTTOPOOLING = 1
AND SUBSTRING(S.ACCOUNTCODE,1,1) = '5'
AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS') 
AND S.L_01 = 'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL
AND SUBSTRING(CONT.ACCOUNTCODE,1,1) IN ('1','2','3','4','5')
AND FREQUENCY = 3--2
AND AT2.ACCOUNTINGTREATMENTID NOT IN (100138,100106) -- HARD CODE NOT TO LOAD PCLAE AND POCR



	
				----------------------------------------  Insert Premium Booking Pooling --Treatment ID 100131 -----------------------------------------
	
INSERT INTO DBO.SUBLEDGER_V6 (ACCOUNTINGTREATMENTID,  PERIOD,     ACCOUNTCODE,      TRANSACTIONREFERENCE,   TRANSACTIONDATE,  AMOUNT,     DEBITCREDIT,      CONVERSIONCODE,      
CONVERSIONRATE,   OTHERAMOUNT,      JOURNALTYPE,      JOURNALSOURCE,    DESCRIPTION,      LEGALENTITY,[L_01] ,    [L_02],     [L_03],     
[L_04],[L_05],    [L_06],     [L_07],[L_08],    [L_09],     [L_10],     SUBJECTTOPOOLING,      DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4])

SELECT AT2.ACCOUNTINGTREATMENTID, 
S.PERIOD,   
CONT.ACCOUNTCODE, 
CUST.TRANSACTIONREFERENCE, 
S.TRANSACTIONDATE,      
ROUND(CASE WHEN P.LEGALENTITY = 'USP' THEN CAST(AMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) * -1 ELSE ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2) AS AMOUNT,
CASE WHEN AT2.ACCOUNTINGTREATMENTID IN(100140 ) THEN S.DEBITCREDIT  ELSE CASE WHEN S.DEBITCREDIT = 'C' THEN 'D' ELSE 'C' END 
         
END AS CREDITDEBIT,
S.CONVERSIONCODE,
S.CONVERSIONRATE, 
ROUND(CASE WHEN P.LEGALENTITY = 'USP' THEN CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) * -1 ELSE ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2) AS OTHERAMOUNT,
--CAST(OTHERAMOUNT  * .90000 AS DECIMAL(15,3)) AS OTHERAMOUNT,    
CUST.JOURNALTYPE, CUST.JOURNALSOURCE,     CUST.[DESCRIPTION],     S.LEGALENTITY,    P.LEGALENTITY ,     S.[L_02],   S.[L_03],   
S.[L_04],   S.[L_05],   S.[L_06],   S.[L_07],   S.[L_08],   S.[L_09],   S.[L_10],   0 AS SUBJECTTOPOOLING, S.DUEDATE,S.SOURCESYSTEM,S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY
WHERE PERIOD = @Period
AND SUBJECTTOPOOLING = 1 
--          AND SUBSTRING(S.ACCOUNTCODE,1,1) IN ('1','2','3','4','5') 
AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS','CLAIM RESERVES') 
AND S.[L_01] = 'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL
--          AND SUBSTRING(CONT.ACCOUNTCODE,1,1) IN ('1','2','3','4','5')
AND FREQUENCY = 3--2
AND AT2.ACCOUNTINGTREATMENTID NOT IN (100138,100106) -- HARD CODE NOT TO LOAD PCLAE AND POCR
AND AT2.ACCOUNTINGTREATMENTID  IN (100131)  --REMOVE IT LATER
------------------------------------------------
---accounting treatment 100137,100055

INSERT INTO DBO.SUBLEDGER_V6 (ACCOUNTINGTREATMENTID,  PERIOD,     ACCOUNTCODE,      TRANSACTIONREFERENCE,   TRANSACTIONDATE,  AMOUNT,     DEBITCREDIT,      CONVERSIONCODE,      
CONVERSIONRATE,   OTHERAMOUNT,      JOURNALTYPE,      JOURNALSOURCE,    DESCRIPTION,      LEGALENTITY,[L_01] ,    [L_02],     [L_03],     
[L_04],[L_05],    [L_06],     [L_07],[L_08],    [L_09],     [L_10],     SUBJECTTOPOOLING,      DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4])

SELECT AT2.ACCOUNTINGTREATMENTID, 
S.PERIOD,   
CONT.ACCOUNTCODE, 
CUST.TRANSACTIONREFERENCE, 
S.TRANSACTIONDATE,      

(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) AS AMOUNT,
CASE WHEN AMOUNT > 0 THEN 'C' ELSE 'D' END AS DEBITCREDIT,
S.CONVERSIONCODE,
S.CONVERSIONRATE, 
(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) AS OTHERAMOUNT,
CUST.JOURNALTYPE, 
CUST.JOURNALSOURCE,
CUST.[DESCRIPTION],
S.LEGALENTITY,
P.LEGALENTITY,
S.[L_02],
S.[L_03],   
S.[L_04],
S.[L_05],
S.[L_06],
S.[L_07],
S.[L_08],
S.[L_09],
S.[L_10], 
0 AS SUBJECTTOPOOLING,
S.DUEDATE,
S.SOURCESYSTEM,
S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY

WHERE PERIOD = @period AND AT2.ACCOUNTINGTREATMENTID  IN (100137,100055)
AND SUBJECTTOPOOLING = 1 
AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS','CLAIM RESERVES') 
AND S.[L_01] = 'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL
AND FREQUENCY = 3--2


-----------------------------------------------------------------------------------------------------------------------------------------
----accounting treatment 100139			      
	INSERT INTO DBO.SUBLEDGER_V6 (ACCOUNTINGTREATMENTID,  PERIOD,     ACCOUNTCODE,      TRANSACTIONREFERENCE,   TRANSACTIONDATE,  AMOUNT,     DEBITCREDIT,      CONVERSIONCODE,      
CONVERSIONRATE,   OTHERAMOUNT,      JOURNALTYPE,      JOURNALSOURCE,    DESCRIPTION,      LEGALENTITY,[L_01] ,    [L_02],     [L_03],     
[L_04],[L_05],    [L_06],     [L_07],[L_08],    [L_09],     [L_10],     SUBJECTTOPOOLING,      DUEDATE,SOURCESYSTEM,GENERALDESC,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4])

SELECT AT2.ACCOUNTINGTREATMENTID,   S.PERIOD,   CONT.ACCOUNTCODE, CUST.TRANSACTIONREFERENCE,      S.TRANSACTIONDATE,      

CASE WHEN AT2.ACCOUNTINGTREATMENTID = 100139 THEN      
ROUND(CASE WHEN P.LEGALENTITY IN ( 'USP','USL') THEN CAST(AMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) * 1 ELSE ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2)
ELSE ROUND(CASE WHEN P.LEGALENTITY = 'USP' THEN CAST(AMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) * -1 ELSE ABS(CAST(AMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2) END AS AMOUNT,
--CASE WHEN P.LEGALENTITY = 'USP' THEN S.DEBITCREDIT 
--         ELSE CASE WHEN S.DEBITCREDIT = 'C' THEN 'D' ELSE 'C' END /*OLD CODE CHANGED BY RAMANPREET TESTED OTHER AT'S */
--   END AS CREDITDEBIT1,
CASE WHEN AT2.ACCOUNTINGTREATMENTID = 100139 THEN S.DEBITCREDIT
ELSE ( CASE WHEN S.DEBITCREDIT = 'C' THEN 'D' ELSE 'C' END ) END AS CREDITDEBIT,
S.CONVERSIONCODE, S.CONVERSIONRATE, 
CASE WHEN AT2.ACCOUNTINGTREATMENTID = 100139 THEN 
ROUND(CASE WHEN P.LEGALENTITY IN ( 'USP','USL') THEN CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) * 1 ELSE ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2)
ELSE    
ROUND(CASE WHEN P.LEGALENTITY = 'USP' THEN CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) 
ELSE CASE WHEN AMOUNT > 0 THEN ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) * -1 ELSE ABS(CAST(OTHERAMOUNT * .90000 AS DECIMAL(15,3)) ) END
END,2) END AS OTHERAMOUNT,
--CAST(OTHERAMOUNT  * .90000 AS DECIMAL(15,3)) AS OTHERAMOUNT,    
CUST.JOURNALTYPE, CUST.JOURNALSOURCE,     CUST.[DESCRIPTION],     S.LEGALENTITY,    P.LEGALENTITY ,     S.[L_02],   S.[L_03],   
S.[L_04],   S.[L_05],   S.[L_06],   S.[L_07],   S.[L_08],   S.[L_09],   S.[L_10],   0 AS SUBJECTTOPOOLING, S.DUEDATE,S.SOURCESYSTEM,S.GENERALDESC
,[REPORTINGAMOUNT_3],[REPORTINGAMOUNT_4]
FROM SUBLEDGER_V6 S
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT
ON AT.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID 
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT1 ON
AT.ACCOUNTINGTREATMENTID = CONT1.ACCOUNTINGTREATMENTID
AND S.ACCOUNTCODE = CONT1.ACCOUNTCODE
JOIN ADMIN.ACCOUNTINGTREATMENT_V6 AT2     
ON    AT2.ACCOUNTINGTREATMENTID = AT.POOLINGACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CONT
ON CONT.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
JOIN ADMIN.ACCOUNTINGTREATMENTPOOLING_V6 P
ON AT2.ACCOUNTINGTREATMENTID = P.ACCOUNTINGTREATMENTID
AND CONT.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLID
AND CONT1.ACCOUNTINGTREATMENTCONTROLID = P.ACCOUNTINGTREATMENTCONTROLIDSOURCE
JOIN ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUST
ON CUST.ACCOUNTINGTREATMENTID = AT2.ACCOUNTINGTREATMENTID
AND CUST.LEGALENTITY = S.LEGALENTITY
WHERE PERIOD = @PERIOD AND SUBJECTTOPOOLING = 1

AND AT.SUBJECTAREA IN ('PREMIUM','CLAIMS','CLAIM RESERVES') 
AND S.[L_01] =  'USL'
AND AT.POOLINGACCOUNTINGTREATMENTID IS NOT NULL

AND FREQUENCY = 3 AND AT2.ACCOUNTINGTREATMENTID = 100139

--------------------------------------------------------------------------------------------------------			                      
--Treatment 100153,100154,100155,100156,100238,100239,100240,100241

INSERT INTO [dbo].[SubLedger_V6]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[L_01]
           ,[L_02]
           ,[L_03]
           ,[L_04]
           ,[L_05]
           ,[L_06]
           ,[L_07]
           ,[L_08]
           ,[L_09]
           ,[L_10]
           ,[SubjectToPooling]
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]
           ,[DueDate]
           ,[DateAdded]
           ,[CATA_LOB]
           ,[SourceSystem]
           ,[Policy_Number]
           ,[PaymentMethod]
           ,[ICPPercentage]
           ,[CommissionICPPercent]
           ,[FETICPPercent]
           ,[ReportingAmount_3]
           ,[ReportingAmount_4]
           ,[GeneralDesc]
           ,[GD9])
 
select p.AccountingTreatmentID, s.Period, p.AccountCode, s.TransactionDate, 
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		--New Version
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END AMOUNT,
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		CASE
		   WHEN (Amount * -1) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
	ELSE
		CASE
		   WHEN (Amount) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
END DebitCredit,
s.ConversionCode, 
s.ConversionRate,
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END OTHERAMOUNT	,
	CUST.JournalType, cust.JournalSource,cust.TransactionReference,
	 cust.Description, s.LegalEntity,	
	  p.LegalEntity AS [L_01],
      s.[L_02],
      s.[L_03],
      s.[L_04],
      s.[L_05],
      s.[L_06],
      s.[L_07],
      s.[L_08],
      s.[L_09],
      s.[L_10],
	  0 as SubjectToPooling,
	  0 as SubjectToICP,
	  0 as SubjectToICPAssumption,
      s.DueDate,
	  [DateAdded],
      NULL [CATA_LOB],
	  cust.SourceSystem
	  ,NULL [Policy_Number]
      ,NULL [PaymentMethod]
      ,NULL [ICPPercentage]
      ,NULL [CommissionICPPercent]
      ,NULL [FETICPPercent]
      ,NULL [ReportingAmount_3]
      ,NULL [ReportingAmount_4]
      ,[GeneralDesc]
      ,NULL [GD9]

	 --,CASE When s.TransactionReference = 'DedRec' Then 'DedRec' Else 'DedPaid' End UseTransactionReference
	 from dbo.SubLedger_V6 s 
		join admin.AccountingTreatmentPooling_V6 p
		on p.AccountingTreatmentIDSource = s.AccountingTreatmentID
		join admin.AccountingTreatmentControl_V6 c
		on c.AccountingTreatmentID = p.AccountingTreatmentIDSource
		and c.AccountingTreatmentControlID = p.AccountingTreatmentControlIDSource
		and s.AccountCode = c.AccountCode
		join admin.AccountingTreatmentControl_V6 cont
		on cont.AccountingTreatmentControlID = p.AccountingTreatmentControlID
		and cont.LegalEntity = p.LegalEntity
		and cont.AccountingTreatmentID = p.AccountingTreatmentID
		and cont.LegalEntity = p.LegalEntity
		join admin.AccountingTreatmentCustomizations_V6 cust
		on cust.AccountingTreatmentID = p.AccountingTreatmentID
		and cust.LegalEntity = p.LegalEntity
where s.Period = @period--?
		and s.SubjectToPooling = 1
		and s.L_01 = 'USL'
		and s.AccountingTreatmentID in ('100005','100144')
		and p.AccountCode like '1%'
		and cust.Frequency = 3	--?

		
		union all
	
select p.AccountingTreatmentID, s.Period, p.AccountCode,  s.TransactionDate, 
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		--New Version
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END AMOUNT,
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		CASE
		   WHEN (Amount * -1) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
	ELSE
		CASE
		   WHEN (Amount) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
END DebitCredit,
s.ConversionCode, 
s.ConversionRate,
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END OTHERAMOUNT	,
 
	 CUST.JournalType, cust.JournalSource,cust.TransactionReference,
	 cust.Description, s.LegalEntity,	
	  p.LegalEntity AS [L_01],
      s.[L_02],
      s.[L_03],
      s.[L_04],
      s.[L_05],
      s.[L_06],
      s.[L_07],
      s.[L_08],
      s.[L_09],
      s.[L_10],

	 0 as SubjectToPooling,
	 0 as SubjectToICP,
	 0 as SubjectToICPAssumption,
     s.DueDate,
	 [DateAdded],
     NULL [CATA_LOB],
	 cust.SourceSystem
     ,NULL [Policy_Number]
      ,NULL [PaymentMethod]
      ,NULL [ICPPercentage]
      ,NULL [CommissionICPPercent]
      ,NULL [FETICPPercent]
      ,NULL [ReportingAmount_3]
      ,NULL [ReportingAmount_4]
      ,[GeneralDesc]
      ,NULL [GD9]
	 --,CASE When s.TransactionReference = 'DedRec' Then 'DedRec' Else 'DedPaid' End UseTransactionReference
from dbo.SubLedger_V6 s 
		join admin.AccountingTreatmentPooling_V6 p
		on p.AccountingTreatmentIDSource = s.AccountingTreatmentID
		join admin.AccountingTreatmentControl_V6 c
		on c.AccountingTreatmentID = p.AccountingTreatmentIDSource
		and c.AccountingTreatmentControlID = p.AccountingTreatmentControlIDSource
		and s.AccountCode = c.AccountCode
		join admin.AccountingTreatmentControl_V6 cont
		on cont.AccountingTreatmentControlID = p.AccountingTreatmentControlID
		and cont.LegalEntity = p.LegalEntity
		and cont.AccountingTreatmentID = p.AccountingTreatmentID
		and cont.LegalEntity = p.LegalEntity
		join admin.AccountingTreatmentCustomizations_V6 cust
		on cust.AccountingTreatmentID = p.AccountingTreatmentID
		and cust.LegalEntity = p.LegalEntity
		where s.Period  = @period--?
		and s.SubjectToPooling = 1
		and s.L_01 = 'USL'
		and s.AccountingTreatmentID in ('100005','100144')
		and p.AccountCode like '2%'	
		and cust.Frequency = 3--?

union all
	
select p.AccountingTreatmentID, s.Period, p.AccountCode, s.TransactionDate, 
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		--New Version
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END AMOUNT,
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		CASE
		   WHEN (Amount * -1) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
	ELSE
		CASE
		   WHEN (Amount) > 0 
				  THEN cont.CreditDebit 
				  ELSE cont.ContraCreditDebit 
		   END
END DebitCredit,
s.ConversionCode, s.ConversionRate, 
CASE
	WHEN S.AccountingTreatmentID = '100005' THEN
		ROUND(((Amount * -1) * cont.Multiplier)* p.PoolingFactor1,3)
	ELSE
		ROUND(((Amount) * cont.Multiplier)* p.PoolingFactor1,3)
	END OTHERAMOUNT	,

	 CUST.JournalType, cust.JournalSource,cust.TransactionReference,cust.Description , 
	 s.LegalEntity,	
	 p.LegalEntity AS [L_01],
      s.[L_02],
      s.[L_03],
      s.[L_04],
      s.[L_05],
      s.[L_06],
      s.[L_07],
      s.[L_08],
      s.[L_09],
      s.[L_10],
	  0 as SubjectToPooling,
	  0 as SubjectToICP,
	  0 as SubjectToICPAssumption,
      s.DueDate,
	  [DateAdded],
      NULL [CATA_LOB],
	  s.SourceSystem
	  ,NULL [Policy_Number]
      ,NULL [PaymentMethod]
      ,NULL [ICPPercentage]
      ,NULL [CommissionICPPercent]
      ,NULL [FETICPPercent]
      ,NULL [ReportingAmount_3]
      ,NULL [ReportingAmount_4]
      ,[GeneralDesc]
      ,NULL [GD9]
	 --,CASE When s.TransactionReference = 'DedRec' Then 'DedRec' Else 'DedPaid' End UseTransactionReference
from dbo.SubLedger_V6 s 
		join admin.AccountingTreatmentPooling_V6 p
		on p.AccountingTreatmentIDSource = s.AccountingTreatmentID
		join admin.AccountingTreatmentControl_V6 c
		on c.AccountingTreatmentID = p.AccountingTreatmentIDSource
		and c.AccountingTreatmentControlID = p.AccountingTreatmentControlIDSource
		and s.AccountCode = c.AccountCode
		join admin.AccountingTreatmentControl_V6 cont
		on cont.AccountingTreatmentControlID = p.AccountingTreatmentControlID
		and cont.LegalEntity = p.LegalEntity
		and cont.AccountingTreatmentID = p.AccountingTreatmentID
		and cont.LegalEntity = p.LegalEntity
		join admin.AccountingTreatmentCustomizations_V6 cust
		on cust.AccountingTreatmentID = p.AccountingTreatmentID
		and cust.LegalEntity = p.LegalEntity
		where s.Period  = @period
		and s.SubjectToPooling = 1
		and s.L_01 = 'USL'
		and s.AccountingTreatmentID in ('100005','100144')
		and p.AccountCode like '5%'	
		and cust.Frequency = 3 --?
------------------------------------------------------
--Treatment 100138

Insert into dbo.SubLedger_v6 
    (
       [AccountingTreatmentID]
      ,[Period]
      ,[AccountCode]
	  ,[TransactionReference]
      ,[TransactionDate]
      ,[Amount]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]
      ,[OtherAmount]
      ,[JournalType]
      ,[JournalSource]
      ,[Description]
      ,[LegalEntity]
      ,[L_01]
      ,[L_02]
      ,[L_03]
      ,[L_04]
      ,[L_05]
      ,[L_06]
      ,[L_07]
      ,[L_08]
      ,[L_09]
      ,[L_10]
      ,[SubjectToPooling]
      ,[SubjectToICP]
      ,[SubjectToICPAssumption]
      ,[DueDate]
      ,[SourceSystem] 
      ,[GeneralDesc]
      )
 
SELECT     -- s.AccountingTreatmentID, t.SubjectArea,
              c.AccountingTreatmentID, -- This is the Pooling's AccountTreatmentID, not the source
              s.Period,     
              c.AccountCode,
              s.TransactionReference,    
              s.TransactionDate,
			 -- s.Amount,
              ROUND(SUM(s.Amount * .9 * c.Multiplier) ,3)  AS Amount,
              CASE WHEN SUM(s.Amount) *.9 > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
              s.ConversionCode,    
              s.ConversionRate,
             ROUND(SUM(s.Amount * .9 * c.Multiplier) ,3)  AS OtherAmount,
              z.JournalType,    
              z.JournalSource,
              s.[Description],     
              --z.LegalEntity,
              --ISNULL(s.L_01,'') AS L_01,
			  s.LegalEntity,
			  C.LegalEntity  AS L_01,
			  ISNULL(s.L_02,'') AS L_02,
			  ISNULL(s.L_03,'') AS L_03,
			  ISNULL(s.L_04,'') AS L_04,
			  ISNULL(s.L_05,'') AS L_05,
			  ISNULL(s.L_06,'') AS L_06,
			  ISNULL(s.L_07,'') AS L_07,
			  ISNULL(s.L_08,'') AS L_08,
			  ISNULL(s.L_09,'') AS L_09,
			  ISNULL(s.L_10,'') AS L_10,
              0 AS SubjectToPooling, -- Because this is Pooling, we hard code to 0, can't ever be subject to
              0 AS SubjectToICP, -- This will never be subject to ICP
              0 AS SubjectToICPAssumption, -- This will never be subject to ICP
              s.DueDate,
              z.SourceSystem,
			  z.SourceSystem AS GD
			  
       FROM 
              dbo.SubLedger_V6 s
       INNER JOIN
              admin.AccountingTreatment_V6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
                     ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger

       INNER JOIN
              admin.AccountingTreatmentControl_V6 c -- Account Codes
                     ON c.AccountingTreatmentID = t.PoolingAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
                      AND c.LegalEntity= s.L_01

       INNER JOIN
              admin.AccountingTreatmentCustomizations_V6 z -- Journal Entry Customizations
                     ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                    -- AND c.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
       WHERE
              s.Period = @period -- Sent in from Package, Period YYYY0MM
             -- AND s.LegalEntity = ('USC') -- Limit to 'DSI' companies, they are the only ones that pool    
			  and S.L_01 ='USL'          
              AND (s.SubjectToPooling = 1) -- Only include transactions that should be pooled
              AND LEFT(s.AccountCode,1) IN ('6','5') -- Only limit to one side of the source transaction
              AND t.SubjectArea IN ('Premium','Claims') -- Only Pool Premium and Claims
              AND c.AccountingTreatmentID = 100138           -- Hard code for JUST PCLAE
       GROUP by
              c.AccountingTreatmentID,Period,c.AccountCode,s.TransactionReference,    
              TransactionDate,c.CreditDebit,c.ContraCreditDebit,ConversionCode,ConversionRate,z.JournalType,
              z.JournalSource, s.[Description],C.LegalEntity,s.LegalEntity,s.L_01,s.L_02,s.L_03,s.L_04,s.L_05,s.L_06,s.L_07,s.L_08,s.L_09,s.L_10,SubjectToPooling, SubjectToICP,
              SubjectToICPAssumption,    DueDate, z.SourceSystem ,Z.Description -- ,s.AccountingTreatmentID, t.SubjectArea  
       HAVING 
              SUM(s.Amount * .9) <> 0


                     
UNION
       
       SELECT --s.AccountingTreatmentID, t.SubjectArea,
              c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
              s.Period,     
              c.AccountCode,
              s.TransactionReference,    
              s.TransactionDate,
			 -- sum(s.Amount),
              ROUND(SUM(s.Amount * .9 * c.Multiplier) ,3)  AS Amount,
              CASE WHEN SUM(s.Amount) *.9 > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
              s.ConversionCode,    
              s.ConversionRate,
              ROUND(SUM(s.Amount * .9 * c.Multiplier) ,3)  AS OtherAmount, 
              z.JournalType,    
              z.JournalSource,
              s.[Description],     
              --z.LegalEntity,
              --ISNULL(s.L_01,'') AS L_01,
			  s.LegalEntity,
			  C.LegalEntity  AS L_01,
			  ISNULL(s.L_02,'') AS L_02,
			  ISNULL(s.L_03,'') AS L_03,
			  ISNULL(s.L_04,'') AS L_04,
			  ISNULL(s.L_05,'') AS L_05,
			  ISNULL(s.L_06,'') AS L_06,
			  ISNULL(s.L_07,'') AS L_07,
			  ISNULL(s.L_08,'') AS L_08,
			  ISNULL(s.L_09,'') AS L_09,
			  ISNULL(s.L_10,'') AS L_10,
              0 AS SubjectToPooling, -- Because this is Pooling, we hard code to 0, can't ever be subject to
              0 AS SubjectToICP, -- This will never be subject to ICP
              0 AS SubjectToICPAssumption, -- This will never be subject to ICP
              s.DueDate,
              z.SourceSystem,
			 z.SourceSystem AS GD
       FROM 
              dbo.SubLedger_V6 s
       INNER JOIN
              admin.AccountingTreatment_V6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
                     ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
       INNER JOIN
              admin.AccountingTreatmentControl_V6 c -- Account Codes
                     ON c.AccountingTreatmentID = t.PoolingAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
       INNER JOIN
              admin.AccountingTreatmentCustomizations_V6 z -- Journal Entry Customizations
                     ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   -- AND c.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
       WHERE
              s.Period = @period -- Sent in from Package, Period YYYY0MM
              AND  s.L_01 = ('USL') -- Limit to 'DSI' companies, they are the only ones that pool              
              AND (s.SubjectToPooling = 1) -- Only include transactions that should be pooled
              AND LEFT(s.AccountCode,1) IN ('6','5') -- Only limit to one side of the source transaction
              AND t.SubjectArea IN ('Premium','Claims') -- Only Pool Premium and Claims
              AND c.LegalEntity = 'USP' -- Hard coding this to get the DNA Side and admin table entires for DNA
              AND c.AccountingTreatmentID = 100138 -- Hard code for JUST PCLAE
       GROUP by
              c.AccountingTreatmentID,Period,c.AccountCode,s.TransactionReference,    
              TransactionDate,c.CreditDebit,c.ContraCreditDebit,ConversionCode,ConversionRate,z.JournalType,
              z.JournalSource, s.[Description],	s.LegalEntity,C.LegalEntity,s.L_01,s.L_02,s.L_03,s.L_04,s.L_05,s.L_06,s.L_07,s.L_08,s.L_09,s.L_10,SubjectToPooling, SubjectToICP,
              SubjectToICPAssumption,    DueDate, z.SourceSystem ,Z.Description --,s.AccountingTreatmentID, t.SubjectArea
       HAVING 
              SUM(s.Amount * .9) <> 0
 

----------------------------------------------------------------------------------------

--Treatment 100237

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
						   (
	   [AccountingTreatmentID]
      ,[Period]
      ,[AccountCode]
	  ,[TransactionReference]
      ,[TransactionDate]
      ,[Amount]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]
      ,[OtherAmount]
      ,[JournalType]
      ,[JournalSource]
      ,[Description]
      ,[LegalEntity]
      ,[L_01]
      ,[L_02]
      ,[L_03]
      ,[L_04]
      ,[L_05]
      ,[L_06]
      ,[L_07]
      ,[L_08]
      ,[L_09]
      ,[L_10]
      ,[SubjectToPooling]
      ,[SubjectToICP]
      ,[SubjectToICPAssumption]
      ,[DueDate]
      ,[SourceSystem] 
      ,[GeneralDesc]) 

SELECT              c.AccountingTreatmentID,
                     s.Period,     
                     c.AccountCode,
                     z.TransactionReference AS TransactionReference,
                     CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
                     ROUND(SUM(s.Amount) * .9 * c.Multiplier,3) AS Amount,
                     CASE WHEN SUM(s.Amount) > 0 
                           THEN c.CreditDebit 
                           ELSE c.ContraCreditDebit 
                     END as DebitCredit,
                     'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
                     '1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
                     ROUND(SUM(s.Amount) * .9 * c.Multiplier,3) AS OtherAmount,
                     CASE RIGHT(s.Period,2) 
                           WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
                           ELSE z.JournalType -- Otherwise do th standard
                     END AS JournalType,
                     z.JournalSource,
                     z.[Description],
                     s.LegalEntity,
              ISNULL(c.LegalEntity,'') AS L_01, --s.L_01
              ISNULL(s.L_02,'') AS L_02,
                       ISNULL(s.L_03,'') AS L_03,
                       ISNULL(s.L_04,'') AS L_04,
                       ISNULL(s.L_05,'') AS L_05,
                       ISNULL(s.L_06,'') AS L_06,
                       ISNULL(s.L_07,'') AS L_07,
                       ISNULL(s.L_08,'') AS L_08,
                       ISNULL(s.L_09,'') AS L_09,
                       ISNULL(s.L_10,'') AS L_10,      
                     0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
                     0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
                     0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
                     NULL AS DueDate,
                     z.SourceSystem,
                     z.SourceSystem AS GD
              FROM 
                     dbo.SubLedger_V6 s -- Source of paid claim information
              INNER JOIN
                     admin.AccountingTreatmentControl_V6 c -- Account Codes
                           ON c.AccountingTreatmentID = 100237 -- Hard coding to ICP Treatments for ULAE. Can't use self-ref table as this isn't using SubLedger
              INNER JOIN
                     admin.AccountingTreatmentCustomizations_V6 z -- Journal Entry Customizations
                           ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                           AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
              WHERE
                     s.Period = @period
                     AND z.Frequency = 3
                     AND s.AccountingTreatmentID = 100005 -- Limit to losses
                     AND s.AccountCode = '50151' -- Limit to only ALAE
                     AND s.L_01 in( 'USL')-- We only Pool DSI Data
                     AND s.SubjectToPooling = 1 -- We can only process data that is subject to Pooling
              GROUP BY
                     c.AccountingTreatmentID,s.Period,c.AccountCode,z.TransactionReference,
                     c.CreditDebit,c.ContraCreditDebit,z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
                     s.Description,s.LegalEntity,c.LegalEntity,s.L_01,s.L_02,s.L_03,s.L_04,s.L_05,s.L_06,s.L_07,s.L_08,s.L_09,s.L_10,z.SourceSystem,Z.Description              
              HAVING 
                     SUM(s.Amount) * .9 <> 0
------------------------------------------


			      
SET @VN_ROWS_PROCESSED = ROWCOUNT_BIG()
SET @VN_LAST_PROCESSED_EVENT_ID = SCOPE_IDENTITY()
SET @VDT_PROCESS_END_DATETIME = CURRENT_TIMESTAMP
SELECT  @VN_MAX_EVENT_ID = ISNULL(@VN_LAST_PROCESSED_EVENT_ID,
@VN_MAX_EVENT_ID)
                                         
SELECT @VDT_DATA_DATETIME = (SELECT SQL_DATE FROM ETL.DBO.DAY WHERE TODAY = 1)    

/*UPDATE ETL_CONTROLLER:*/
                       
EXEC ETL.DBO.UPDATE_ETL_CONTROLLER @PS_PROCESS_NAME = @VS_PROCESS_NAME,
@PN_ROWS_PROCESSED = @VN_ROWS_PROCESSED,
@PDT_DATA_DATETIME = @VDT_DATA_DATETIME,
@PDT_PROCESS_START_DATETIME = @VDT_PROCESS_START_DATETIME,
@PDT_PROCESS_END_DATETIME = @VDT_PROCESS_END_DATETIME,
@PN_ERROR_NUMBER = @VN_ERROR, @PS_COMMENT = NULL,
@PN_MAX_PROCESSED_EVENT_ID = @VN_MAX_EVENT_ID						
						
COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
IF @@TRANCOUNT > 0 
BEGIN
ROLLBACK TRANSACTION ;
END

SET @VDT_PROCESS_END_DATETIME = CURRENT_TIMESTAMP

SET @VS_USER_MESSAGE = 'ERROR: LOADING DESTINATION_TABLE_NAME BETWEEN '
+ CAST(@VN_LAST_PROCESSED_EVENT_ID + 1 AS VARCHAR) + ' AND '
+ CAST(@VN_MAX_EVENT_ID AS VARCHAR) + '.'

/*UPDATE ETL_CONTROLLER:*/

EXEC ETL.DBO.UPDATE_ETL_CONTROLLER @PS_PROCESS_NAME = @VS_PROCESS_NAME,
@PN_ROWS_PROCESSED = @VN_ROWS_PROCESSED,
@PDT_PROCESS_START_DATETIME = @VDT_PROCESS_START_DATETIME,
@PDT_DATA_DATETIME = @VDT_DATA_DATETIME,
@PDT_PROCESS_END_DATETIME = @VDT_PROCESS_END_DATETIME,
@PN_ERROR_NUMBER = @VN_ERROR, @PS_COMMENT = @VS_USER_MESSAGE,
@PN_MAX_PROCESSED_EVENT_ID = @VN_MAX_EVENT_ID
            
/*LOG ERROR IN ERROR_LOG TABLE */

EXEC ETL.DBO.INSERT_ERROR_LOG @PROCESS_NAME = @VS_PROCESS_NAME,
@OBJECT_NAME = @VS_OBJECT_NAME, @USER_MESSAGE = @VS_USER_MESSAGE,
@STATUS = 0, @REMEDY = 'CONTACT EDW TEAM'

/*RAISE ERROR TO SQL AGENT*/

SET @VS_USER_MESSAGE = ERROR_MESSAGE() ;
SET @VN_ERROR_SEVERITY = ERROR_SEVERITY() ;
SET @VN_ERROR_STATE = ERROR_STATE() ;

RAISERROR ( @VS_USER_MESSAGE, @VN_ERROR_SEVERITY, @VN_ERROR_STATE )

END CATCH








































