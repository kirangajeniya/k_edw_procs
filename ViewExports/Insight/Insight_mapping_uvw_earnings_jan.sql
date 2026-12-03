









CREATE VIEW [mapping].[uvw_earnings]
AS




SELECT  MAX(e.earnings_key) earnings_key ,
        ap.accounting_period_code ,
        ap.accounting_period_key ,
        p.policy_reference ,
        e.policy_mapping_key ,
        --e.policy_section_mapping_key ,
        p.inception_date ,
        p.expiry_date ,
        bt.business_type_name ,
        pf.policy_form_name ,
        c.currency_code ,
        c.currency_mapping_key ,
        tt.transaction_type_mapping_key ,
        SUM(e.premium_ORIG) premium_ORIG ,
        SUM(e.deductions_ORIG) DAC_ORIG ,
        SUM(e.earned_to_date_ORIG) earned_to_date_ORIG ,
        SUM(e.unearned_to_date_ORIG) unearned_to_date_ORIG ,

		CASE
			WHEN e2.premium_ORIG IS NULL
				THEN SUM(e.premium_ORIG)
			WHEN SUM(e.premium_ORIG) >= e2.premium_ORIG
				THEN SUM(e.premium_ORIG) - e2.premium_ORIG
			ELSE (e2.premium_ORIG - SUM(e.premium_ORIG)) * -1
		END										premium_movement_ORIG,

		CASE
			WHEN e2.deductions_ORIG IS NULL
				THEN SUM(e.deductions_ORIG)
			WHEN SUM(e.deductions_ORIG) >= e2.deductions_ORIG
				THEN (SUM(e.deductions_ORIG) - e2.deductions_ORIG)
			ELSE (e2.deductions_ORIG - SUM(e.deductions_ORIG))  * -1
		END										DAC_movement_ORIG,
	    
		CASE 
			WHEN e2.earned_to_date_ORIG IS NULL
				THEN SUM(e.earned_to_date_ORIG)
			WHEN SUM(e.earned_to_date_ORIG) >= ISNULL(e2.earned_to_date_ORIG,0)
				THEN SUM(e.earned_to_date_ORIG) - ISNULL(e2.earned_to_date_ORIG,0)
            ELSE (ISNULL(e2.earned_to_date_ORIG,0) - SUM(e.earned_to_date_ORIG)) * -1
        END earned_this_period_ORIG ,
        
		CASE 
			WHEN e2.unearned_to_date_ORIG IS NULL
				THEN SUM(e.unearned_to_date_ORIG)
            WHEN SUM(e.earned_to_date_ORIG) >= ISNULL(e2.earned_to_date_ORIG,0)
				THEN (SUM(e.earned_to_date_ORIG) - ISNULL(e2.earned_to_date_ORIG,0)) * -1
            ELSE ISNULL(e2.earned_to_date_ORIG,0) - SUM(e.earned_to_date_ORIG)
        END unearned_this_period_ORIG ,

        SUM(e.DAC_to_date_ORIG) DAC_to_date_ORIG ,        
		CASE 
			WHEN e2.DAC_to_date_ORIG IS NULL 
				THEN SUM(e.DAC_to_date_ORIG)
            ELSE SUM(e.DAC_to_date_ORIG) - ISNULL(e2.DAC_to_date_ORIG, 0)
        END DAC_this_period_ORIG ,



        SUM(e.premium_USD) premium_USD ,
        SUM(e.deductions_USD) DAC_USD ,
        SUM(e.earned_to_date_USD) earned_to_date_USD ,
        SUM(e.unearned_to_date_USD) unearned_to_date_USD ,
		CASE
			WHEN e2.premium_USD IS NULL
				THEN SUM(e.premium_USD)
			WHEN SUM(e.premium_USD) >= e2.premium_USD
			THEN SUM(e.premium_USD) - e2.premium_USD
		ELSE (e2.premium_USD - SUM(e.premium_USD)) * -1
		END										premium_movement_USD,

		CASE
			WHEN e2.deductions_USD IS NULL
				THEN SUM(e.deductions_USD)
			WHEN SUM(e.deductions_USD) >= e2.deductions_USD
				THEN (SUM(e.deductions_USD) - e2.deductions_USD)
			ELSE (e2.deductions_USD - SUM(e.deductions_USD))  * -1
		END										DAC_movement_USD,
        
		CASE 
			WHEN e2.earned_to_date_USD IS NULL
				THEN SUM(e.earned_to_date_USD)
			WHEN SUM(e.earned_to_date_USD) >= ISNULL(e2.earned_to_date_USD,0)
				THEN SUM(e.earned_to_date_USD) - ISNULL(e2.earned_to_date_USD,0)
            ELSE (ISNULL(e2.earned_to_date_USD,0) - SUM(e.earned_to_date_USD)) * -1
        END earned_this_period_USD,

        CASE WHEN e2.unearned_to_date_USD IS NULL
             THEN SUM(e.unearned_to_date_USD)
             WHEN SUM(e.earned_to_date_USD) >= ISNULL(e2.earned_to_date_USD,0)
				THEN (SUM(e.earned_to_date_USD) - ISNULL(e2.earned_to_date_USD,0)) * -1
            ELSE ISNULL(e2.earned_to_date_USD,0) - SUM(e.earned_to_date_USD)
        END unearned_this_period_USD ,

        SUM(e.DAC_to_date_USD) DAC_to_date_USD ,
        CASE WHEN e2.DAC_to_date_USD IS NULL THEN SUM(e.DAC_to_date_USD)
             ELSE SUM(e.DAC_to_date_USD) - ISNULL(e2.DAC_to_date_USD, 0)
        END DAC_this_period_USD ,
        MAX(e.insert_datetime) insert_datetime
FROM    Insight.mapping.earnings e
        INNER JOIN Insight.mapping.policies p ON e.policy_mapping_key = p.policy_mapping_key
        INNER JOIN Insight.dbo.accounting_periods ap ON e.accounting_period_key = ap.accounting_period_key
        INNER JOIN Insight.dbo.business_types bt ON p.business_type_key = bt.business_type_key
        INNER JOIN Insight.mapping.policy_forms pf ON p.form_mapping_key = pf.policy_form_mapping_key
        INNER JOIN Insight.mapping.currencies c ON e.currency_mapping_key = c.currency_mapping_key
        LEFT JOIN ( SELECT  ap.accounting_period_code ,
                            ap.accounting_period_key ,
                            p.policy_reference ,
                            e.policy_mapping_key ,
                            --e.policy_section_mapping_key ,
                            p.inception_date ,
                            p.expiry_date ,
                            bt.business_type_name ,
                            pf.policy_form_name ,
                            c.currency_code ,
                            c.currency_mapping_key ,
                            SUM(e.premium_ORIG) premium_ORIG ,
							SUM(e.deductions_ORIG) deductions_ORIG ,
                            SUM(e.earned_to_date_ORIG) earned_to_date_ORIG ,
                            SUM(e.unearned_to_date_ORIG) unearned_to_date_ORIG ,
                            SUM(e.DAC_to_date_ORIG) DAC_to_date_ORIG ,
                            SUM(e.premium_USD) premium_USD ,
							SUM(e.deductions_USD) deductions_USD ,
                            SUM(e.earned_to_date_USD) earned_to_date_USD ,
                            SUM(e.unearned_to_date_USD) unearned_to_date_USD ,
                            SUM(e.DAC_to_date_USD) DAC_to_date_USD
                    FROM    Insight.mapping.earnings e
                            INNER JOIN Insight.mapping.policies p ON e.policy_mapping_key = p.policy_mapping_key
                            INNER JOIN Insight.dbo.accounting_periods ap ON e.accounting_period_key = ap.accounting_period_key
                            INNER JOIN Insight.dbo.business_types bt ON p.business_type_key = bt.business_type_key
                            INNER JOIN Insight.mapping.policy_forms pf ON p.form_mapping_key = pf.policy_form_mapping_key
                            INNER JOIN Insight.mapping.currencies c ON e.currency_mapping_key = c.currency_mapping_key
                    WHERE   1 = 1
                            AND UPPER(bt.business_type_name) = 'ASSUMED'
                            --AND e.policy_mapping_key IN (
                            --SELECT  policy_mapping_key
                            --FROM    insight.mapping.policies
                            --WHERE   policy_reference = 'P01425D12A' )
                    GROUP BY ap.accounting_period_code ,
                            ap.accounting_period_key ,
                            p.policy_reference ,
                            e.policy_mapping_key ,
                            --e.policy_section_mapping_key ,
                            p.inception_date ,
                            p.expiry_date ,
                            bt.business_type_name ,
                            pf.policy_form_name ,
                            c.currency_code ,
                            c.currency_mapping_key
                  ) e2 ON e.policy_mapping_key = e2.policy_mapping_key
                          --AND e.policy_section_mapping_key = e2.policy_section_mapping_key
                          AND e.currency_mapping_key = e2.currency_mapping_key
                          AND e.accounting_period_key = e2.accounting_period_key
                          + 1
        CROSS JOIN Insight.mapping.transaction_types tt
WHERE   1 = 1
        AND UPPER(tt.transaction_type_group) = 'EARNINGS'
        AND UPPER(tt.transaction_type_code) = 'EARN01'
        AND UPPER(bt.business_type_name) = 'ASSUMED'
        --AND e.policy_mapping_key IN (
        --SELECT  policy_mapping_key
        --FROM    insight.mapping.policies
        --WHERE   policy_reference = 'P01425D12A' )
GROUP BY ap.accounting_period_code ,
        ap.accounting_period_key ,
        p.policy_reference ,
        e.policy_mapping_key ,
        --e.policy_section_mapping_key ,
        p.inception_date ,
        p.expiry_date ,
        bt.business_type_name ,
        pf.policy_form_name ,
        c.currency_code ,
        c.currency_mapping_key ,
        e2.earned_to_date_ORIG ,
        e2.earned_to_date_USD ,
        tt.transaction_type_mapping_key ,
        e2.DAC_to_date_ORIG ,
        e2.DAC_to_date_USD ,
        e2.unearned_to_date_ORIG ,
        e2.unearned_to_date_USD,
		e2.premium_ORIG,
		e2.premium_USD,
		e2.deductions_ORIG,
		e2.deductions_USD













