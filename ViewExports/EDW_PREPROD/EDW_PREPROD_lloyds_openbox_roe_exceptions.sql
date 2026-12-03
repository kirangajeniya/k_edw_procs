
CREATE VIEW lloyds.openbox_roe_exceptions
AS
   
WITH    PremiumROE
          AS ( SELECT   pl.lPolicyLiabilityKey ,
                        ps.sSectionReference ,
                        pa.nVersion ,
                        ac.dOldValue ,
                        ah.dtDateAmended ,
                        su.sName ,
                        pl.dLiabilityPremiumROE dCurrentValue ,
                        ah.lAuditHeaderKey
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyLiability pl ON pl.lPolicyLiabilityKey = ar.lAuditObjectInstanceKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = pl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = pl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
                        LEFT JOIN SRC_LLOYDS_DB..vSecurityUsers su ON su.lSecurityUserKey = ah.lSecurityUserKey
               WHERE    lEntityPropertyKey IN ( 6683 )
             ),
        PremiumCCY
          AS ( SELECT   pl.lPolicyLiabilityKey ,
                        ps.sSectionReference ,
                        ah.lAuditHeaderKey ,
                        cur.SCCY OldValue_CCY ,
                        cur2.SCCY Current_CCY
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur ON cur.lcurrencykey = ac.dOldValue
                        LEFT JOIN SRC_LLOYDS_DB..PolicyLiability pl ON pl.lPolicyLiabilityKey = ar.lAuditObjectInstanceKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur2 ON cur2.lcurrencykey = pl.lLiabilityPremiumCcyKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = pl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = pl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
               WHERE    lEntityPropertyKey = 6682
             ),
        LimitROE
          AS ( SELECT   psl.lPolicySectionLimitKey ,
                        ps.sSectionReference ,
                        pa.nVersion ,
                        ac.dOldValue ,
                        ah.dtDateAmended ,
                        su.sName ,
                        psl.dLimitROE dCurrentValue ,
                        ah.lAuditHeaderKey
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySectionLimit psl ON psl.lPolicySectionLimitKey = ar.lAuditObjectInstanceKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = psl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = psl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
                        LEFT JOIN SRC_LLOYDS_DB..vSecurityUsers su ON su.lSecurityUserKey = ah.lSecurityUserKey
               WHERE    lEntityPropertyKey = 8706
             ),
        LimitCCY
          AS ( SELECT   psl.lPolicySectionLimitKey ,
                        ps.sSectionReference ,
                        cur.SCCY OldValue_CCY ,
                        cur2.SCCY Current_CCY ,
                        ah.lAuditHeaderKey
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur ON cur.lcurrencykey = ac.dOldValue
                        LEFT JOIN SRC_LLOYDS_DB..PolicySectionLimit psl ON psl.lPolicySectionLimitKey = ar.lAuditObjectInstanceKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur2 ON cur2.lcurrencykey = psl.lslLimitCcyKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = psl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = psl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
                        LEFT JOIN SRC_LLOYDS_DB..vSecurityUsers su ON su.lSecurityUserKey = ah.lSecurityUserKey
               WHERE    lEntityPropertyKey = 8694
             ),
        ExcessROE
          AS ( SELECT   psl.lPolicySectionLimitKey ,
                        ps.sSectionReference ,
                        pa.nVersion ,
                        ac.dOldValue ,
                        ah.dtDateAmended ,
                        su.sName ,
                        psl.dSLExcessROE dCurrentValue ,
                        ah.lAuditHeaderKey
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySectionLimit psl ON psl.lPolicySectionLimitKey = ar.lAuditObjectInstanceKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = psl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = psl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
                        LEFT JOIN SRC_LLOYDS_DB..vSecurityUsers su ON su.lSecurityUserKey = ah.lSecurityUserKey
               WHERE    lEntityPropertyKey = 10701
             ),
        ExcessCCY
          AS ( SELECT   psl.lPolicySectionLimitKey ,
                        ps.sSectionReference ,
                        cur.SCCY OldValue_CCY ,
                        cur2.SCCY Current_CCY ,
                        ah.lAuditHeaderKey
               FROM     SRC_LLOYDS_DB..AuditColumns ac
                        INNER JOIN SRC_LLOYDS_DB..AuditRows ar ON ar.lAuditRowsKey = ac.lAuditRowsKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur ON cur.lcurrencykey = ac.dOldValue
                        LEFT JOIN SRC_LLOYDS_DB..PolicySectionLimit psl ON psl.lPolicySectionLimitKey = ar.lAuditObjectInstanceKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicySection ps ON ps.lPolicySectionKey = psl.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB..PolicyActivity pa ON pa.lPolicyActivityKey = psl.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB..AuditHeader ah ON ah.lAuditHeaderKey = ac.lAuditHeaderKey
                        INNER JOIN SRC_LLOYDS_DB..Currency cur2 ON cur2.lcurrencykey = psl.lSLExcessCurrencyKey
                        LEFT JOIN SRC_LLOYDS_DB..vSecurityUsers su ON su.lSecurityUserKey = ah.lSecurityUserKey
               WHERE    lEntityPropertyKey = 10699
             )
    SELECT  'premium' AS exception_type ,
				--roe.lPolicyLiabilityKey,
            roe.sSectionReference COLLATE Latin1_General_CI_AI AS section_reference ,
				--roe.nVersion,
            roe.dOldValue AS original_value ,
            roe.dtDateAmended AS modify_datetime ,
            roe.sName AS username ,
            roe.dCurrentValue AS current_value ,
            ccy.OldValue_CCY AS original_currency ,
            ccy.Current_CCY AS current_currency
    FROM    PremiumROE roe
            LEFT OUTER JOIN PremiumCCY ccy ON roe.lPolicyLiabilityKey = ccy.lPolicyLiabilityKey
                                              AND roe.sSectionReference = ccy.sSectionReference--;
    UNION ALL
    SELECT  'limit' AS exception_type ,
				--roe.lPolicySectionLimitKey,
            roe.sSectionReference COLLATE Latin1_General_CI_AI AS section_reference ,
				--roe.nVersion,
            roe.dOldValue AS original_value ,
            roe.dtDateAmended AS modify_datetime ,
            roe.sName AS username ,
            roe.dCurrentValue AS current_value ,
            ccy.OldValue_CCY AS original_currency ,
            ccy.Current_CCY AS current_currency
    FROM    LimitRoe roe
            LEFT OUTER JOIN LimitCCY ccy ON roe.lPolicySectionLimitKey = ccy.lPolicySectionLimitKey
                                            AND roe.sSectionReference = ccy.sSectionReference--;
    UNION ALL
    SELECT  'excess' AS exception_type ,
				--roe.lPolicySectionLimitKey,
            roe.sSectionReference COLLATE Latin1_General_CI_AI AS section_reference ,
				--roe.nVersion,
            roe.dOldValue AS original_value ,
            roe.dtDateAmended AS modify_datetime ,
            roe.sName AS username ,
            roe.dCurrentValue AS current_value ,
            ccy.OldValue_CCY AS original_currency ,
            ccy.Current_CCY AS current_currency
    FROM    ExcessROE roe
            LEFT OUTER JOIN ExcessCCY ccy ON roe.lPolicySectionLimitKey = ccy.lPolicySectionLimitKey
                                             AND roe.sSectionReference = ccy.sSectionReference;



