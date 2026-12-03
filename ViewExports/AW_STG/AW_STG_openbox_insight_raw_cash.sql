
CREATE  VIEW openbox_insight.raw_cash
AS
    SELECT  Main.u1_r_corr_uw_ref , --sectionreference ,
        --TOT.sTypeOfTransaction AS CategoryCode ,
            cash.u1_d_ac_mth ,--AS ProcessMonth ,
            cash.u1_c_instal_split_cd ,
            cash.u1_r_instal_no ,
            cash.u1_c_record_type ,
        --CASE cash.u1_c_record_type
        --  WHEN '10' THEN 'Cash'
        --  WHEN '25' THEN 'Treaty'
        --  ELSE cash.u1_c_record_type
        --END AS RecordType ,
            Main.u1_r_lpso_no , -- LPSO_number 
            Main.u1_r_lpso_date , -- LPSO_date 
            Main.u1_r_lpso_ref_ver , -- LPSO_version ,
            cash.u1_c_sett_ccy_is ,-- SettlementCcy ,
            Addtnl.u1_c_orig_ccy ,-- AS OriginalCcy ,
            cash.u1_a_synd_net_amnt ,-- AS net_prem_sett ,
            Addtnl.u1_p_roe , -- as exchange_rate_to_original cash.u1_a_synd_net_amnt * Addtnl.u1_p_roe AS net_prem_orig ,
        --CASE WHEN cash.u1_d_actl_pay_date IS NULL
        --     THEN ( SELECT TOP 1 --logic for non cash payments, use lpso date
        --                    ch.DROE
        --            FROM    SRC_LLOYDS_DB.dbo.CURRENCYROEHISTORY ch
        --                    JOIN SRC_LLOYDS_DB.dbo.CURRENCY c ON c.LCURRENCYKEY = ch.LCURRENCYKEY
        --            WHERE   c.SCCY = Addtnl.u1_c_orig_ccy
        --                    AND Main.u1_r_lpso_date BETWEEN DTACTIVEFROM
        --                                            AND     DTACTIVETO
        --          )
        --     ELSE ( SELECT TOP 1 --logic for cash payments, use actual payment date
        --                    ch.DROE
        --            FROM    SRC_LLOYDS_DB.dbo.CURRENCYROEHISTORY ch
        --                    JOIN SRC_LLOYDS_DB.dbo.CURRENCY c ON c.LCURRENCYKEY = ch.LCURRENCYKEY
        --            WHERE   c.SCCY = Addtnl.u1_c_orig_ccy
        --                    AND cash.u1_d_actl_pay_date BETWEEN DTACTIVEFROM
        --                                               AND    DTACTIVETO
        --          )
        --END AS orig_to_usd_roe ,
            cash.u1_d_actl_pay_date ,
            cash.u1_d_sett_due_date , --  SettlementDueDate,
            cash.u1_c_qualf_cd ,-- type of transaction qualifier code
            source_key
    FROM    AW_SRC.openbox_insight.u1_b_values_cash cash
            INNER JOIN AW_SRC.openbox_insight.u1_1_main Main ON Main.u1_r_transn_key_date = cash.u1_r_transn_key_date
                                                              AND Main.u1_r_transn_key_no = cash.u1_r_transn_key_no
            INNER JOIN AW_SRC.openbox_insight.u1_2_additional Addtnl ON Addtnl.u1_r_transn_key_date = cash.u1_r_transn_key_date
                                                              AND Addtnl.u1_r_transn_key_no = cash.u1_r_transn_key_no
            INNER JOIN AW_SRC.openbox_insight.TypeOfTransactionQualifier TOTQ ON cash.u1_c_qualf_cd = TOTQ.scode
            INNER JOIN AW_SRC.openbox_insight.TypeOfTransaction TOT ON cash.u1_c_category_cd = TOT.sCode
            INNER JOIN AW_SRC.openbox_insight.TypeOfBusinessCategory TBC ON main.u1_c_business = TBC.sCode
            CROSS JOIN ( SELECT TOP 1
                                source_key
                         FROM   insight.dbo.sources
                         WHERE  source_name = 'OPENBOX'
                       ) AS s
    WHERE   1 = 1
            AND Main.u1_r_corr_uw_ref LIKE 'P%' --exclude tirs cash policies that begin with 00
            AND tbc.bdelinked = 0 -- payment in
            AND TOT.sTypeOfTransaction IN ( 'ADDITNL PREMIUM', 'PREMIUM',
                                            'RETURN PREMIUM' )
            AND TOTQ.sTypeOfTransactionQualifier <> 'F.D.O.' --these 'for declaration only' have 0 values but exclude anyway
            AND Main.u1_q_confirmed = 'Y'


