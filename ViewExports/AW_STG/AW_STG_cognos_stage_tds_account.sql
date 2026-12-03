
CREATE VIEW cognos.stage_tds_account
AS
 

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.FGEN.TDS_Account

UNION 

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,(replace((replace(Time_GeniusTransactionDate, 'D', '/')), 'M', '/') + ' 00:00:00') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.websure.TDS_Account

UNION ALL

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.premium_lb.TDS_Account		

 UNION ALL

 SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.premium_hk.tds_account AS ta

UNION ALL

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.premium_sg.TDS_Account

UNION 

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,(replace((replace(Time_GeniusTransactionDate, 'D', '/')), 'M', '/') + ' 00:00:00') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
    ,CAST(AuditNumber AS varchar(17)) AS AuditNumber
		,CAST(EDW_AUDIT_NUMBER AS varchar(17)) AS EDW_Audit_Number
		,CONCATENATED_AUDIT_STRING AS Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,'-9999' AS CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,'-9999' AS BankCode
		,'-9999' AS BankName
		,TransactionRef1 AS transaction_reference
		,'-9999' AS cheque_number
		,'-9999' AS payment_type
		,'-9999' AS voucher_reference
		,source_key
		,'-9999' AS entryusercode
		,1.0 AS exchangerate
		,NULL AS reporting_currency_code_1
		,1.0 AS reporting_currency_rate_1
		,NULL AS reporting_currency_code_2
		,1.0 AS reporting_currency_rate_2
FROM	
		EDW_Staging.genius.TDS_Account

UNION 

	SELECT
		PolicySectionDetailCode				COLLATE DATABASE_DEFAULT,
		RIPolicySectionDetailCode			COLLATE DATABASE_DEFAULT,
		Time_TransactionDate				COLLATE DATABASE_DEFAULT,
		Time_AccountingDate					COLLATE DATABASE_DEFAULT,
		Time_ReportingDate					COLLATE DATABASE_DEFAULT,
		Time_EntryDate						COLLATE DATABASE_DEFAULT,
		Time_AccountedFromDate				COLLATE DATABASE_DEFAULT,
		Time_AccountedToDate				COLLATE DATABASE_DEFAULT,
		Time_AccountingPeriod				COLLATE DATABASE_DEFAULT,
		Time_GeniusTransactionDate			=(replace(replace(
			Time_GeniusTransactionDate,'D','/'),'M','/')+' 00:00:00')
											COLLATE DATABASE_DEFAULT,
		Participant_MinorParticipantCode	COLLATE DATABASE_DEFAULT,
		JournalTypeCode						COLLATE DATABASE_DEFAULT,
		TransactionTypeCode					COLLATE DATABASE_DEFAULT,
		OrigCurrencyCode					COLLATE DATABASE_DEFAULT,
		GrossRICode							COLLATE DATABASE_DEFAULT,
		AuditNumber							COLLATE DATABASE_DEFAULT,
		EDW_Audit_Number					COLLATE DATABASE_DEFAULT,
		Concatenated_Unique_Identifier		=
			CONCATENATED_AUDIT_STRING		COLLATE DATABASE_DEFAULT,
		StatsLedgerSeq						COLLATE DATABASE_DEFAULT,
		StatsHeaderSeq						COLLATE DATABASE_DEFAULT,
		StatsPostingSeq						COLLATE DATABASE_DEFAULT,
		StatsSectionSeq						COLLATE DATABASE_DEFAULT,
		Participant_ShareOfWhole			COLLATE DATABASE_DEFAULT,
		AccountMaster						COLLATE DATABASE_DEFAULT,
		SettlementExchangeDifferenceUSD		COLLATE DATABASE_DEFAULT,
		WriteOffSettlementCurrency			COLLATE DATABASE_DEFAULT,
		WriteOffAmountSettlement			COLLATE DATABASE_DEFAULT,
		WriteOffAmountOrig					COLLATE DATABASE_DEFAULT,
		WriteOffAmountUSD					COLLATE DATABASE_DEFAULT,
		ClosedAmountUSD						COLLATE DATABASE_DEFAULT,
		TotAllocAmtUSD						COLLATE DATABASE_DEFAULT,
		ClosedAmountOrig					COLLATE DATABASE_DEFAULT,
		TotAllocAmtOrig						COLLATE DATABASE_DEFAULT,
		SettlementDueDate					COLLATE DATABASE_DEFAULT,
		Trans_Origin						COLLATE DATABASE_DEFAULT,
		PayeeCode							COLLATE DATABASE_DEFAULT,
		TransDesc							COLLATE DATABASE_DEFAULT,
		AllocationStatus					COLLATE DATABASE_DEFAULT,
		TransactionBranchCode				COLLATE DATABASE_DEFAULT,
		TransactionBrokerCode				COLLATE DATABASE_DEFAULT,
		TransactionInsurerCode				COLLATE DATABASE_DEFAULT,
		TransactionAssuredCode				COLLATE DATABASE_DEFAULT,
		NarrativeGroupCode					COLLATE DATABASE_DEFAULT,
		TransactionRef1						COLLATE DATABASE_DEFAULT,
		TransactionRef2						COLLATE DATABASE_DEFAULT,
		CashTransactionType					=	'-9999',
		PreAllocationGroup					COLLATE DATABASE_DEFAULT,
		TransactionLineOfBusinessCode		COLLATE DATABASE_DEFAULT,
		TransactionASLOB					COLLATE DATABASE_DEFAULT,
		BankCode							=	'-9999',
		BankName							=	'-9999',
		transaction_reference				=	TransactionRef1
											COLLATE DATABASE_DEFAULT,
		cheque_number						=	'-9999',
		payment_type						=	'-9999',
		voucher_reference					=	'-9999',
		source_key,
		entryusercode						=	'-9999',
		exchangerate						=	1.0,
		reporting_currency_code_1			=	NULL,
		reporting_currency_rate_1			=	1.0,
		reporting_currency_code_2			=	NULL,
		reporting_currency_rate_2			=	1.0
	FROM
		EDW_Staging.openbox.TDS_Account

UNION ALL

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.premium_au.TDS_Account
UNION ALL

SELECT	 PolicySectionDetailCode
		,RIPolicySectionDetailCode
		,Time_TransactionDate
		,Time_AccountingDate
		,Time_ReportingDate
		,Time_EntryDate
		,Time_AccountedFromDate 
		,Time_AccountedToDate
		,Time_AccountingPeriod
		--,Time_GeniusTransactionDate
    ,replace(Time_GeniusTransactionDate, '.0000000', '') AS Time_GeniusTransactionDate
		,Participant_MinorParticipantCode
		,JournalTypeCode
		,TransactionTypeCode
		,OrigCurrencyCode
		,GrossRICode
		,AuditNumber
		,EDW_Audit_Number
		,Concatenated_Unique_Identifier
		,StatsLedgerSeq
		,StatsHeaderSeq
		,StatsPostingSeq
		,StatsSectionSeq
		,Participant_ShareOfWhole
		,AccountMaster
		,SettlementExchangeDifferenceUSD
		,WriteOffSettlementCurrency
		,WriteOffAmountSettlement
		,WriteOffAmountOrig
		,WriteOffAmountUSD
		,ClosedAmountUSD
		,TotAllocAmtUSD
		,ClosedAmountOrig
		,TotAllocAmtOrig
		,SettlementDueDate
		,Trans_Origin
		,PayeeCode
		,TransDesc
		,AllocationStatus
		,TransactionBranchCode
		,TransactionBrokerCode
		,TransactionInsurerCode
		,TransactionAssuredCode
		,NarrativeGroupCode
		,TransactionRef1
		,TransactionRef2
		,CashTransactionType
		,PreAllocationGroup
		,TransactionLineOfBusinessCode
		,TransactionASLOB
		,BankCode
		,BankName
		,transaction_reference
		,cheque_number
		,payment_type
		,voucher_reference
		,source_key
		,entryusercode
		,exchangerate
		,reporting_currency_code_1
		,reporting_currency_rate_1
		,reporting_currency_code_2
		,reporting_currency_rate_2
FROM	
		EDW_Staging.eBao.TDS_Account

