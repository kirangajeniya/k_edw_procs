
CREATE VIEW stage_account_document_types AS   
  
--DECLARE @vn_max_key AS INT  
  
--               SELECT   @vn_max_key = ISNULL(MAX(account_document_type_key), 0)  
--               FROM     dbo.account_document_types  
                 
               SELECT   ISNULL(account_document_type_key,  
                               row_number() OVER ( ORDER BY ordr )  
                               --+ @vn_max_key  
                               )   
                               AS account_document_type_key ,  
                        doc_type_cd ,  
                        doc_type_text  
               --INTO     #account_document_types  
               FROM     ( SELECT DISTINCT  
                                    adt.account_document_type_key ,  
                                    dbo.acct_doc.doc_type_cd ,  
                                    adt.doc_type_cd AS ordr ,  
                                    xrf_doc_type.desc_txt AS doc_type_text  
                          FROM      dbo.acct_doc  
                                    INNER JOIN dbo.EDW_ACCTS_ByLine_TrimZeroes  
                                    AS Accts ON dbo.acct_doc.doc_key = Accts.doc_key  
                                    INNER JOIN dbo.sec_users AS sec_users_touch ON Accts.touch_id = sec_users_touch.employee_key  
                                    INNER JOIN dbo.xrf_lob_cds AS xrf_lob_cds ON Accts.pr_cls_cd = xrf_lob_cds.lob_cd  
                                    INNER JOIN dbo.xrf_curr_cds AS settl_xch_rt ON dbo.acct_doc.settl_curr_cd = settl_xch_rt.curr_cd  
                                                              AND dbo.acct_doc.reg_dt = settl_xch_rt.xch_rt_dt  
                                    INNER JOIN dbo.xrf_curr_cds AS orig_xch_rt ON dbo.acct_doc.curr_cd = orig_xch_rt.curr_cd  
                                                              AND dbo.acct_doc.reg_dt = orig_xch_rt.xch_rt_dt  
                                    LEFT OUTER JOIN dbo.sec_users AS sec_users_perm ON dbo.acct_doc.perm_id = sec_users_perm.employee_key  
                                    LEFT OUTER JOIN dbo.sec_users AS sec_users_created ON dbo.acct_doc.create_id = sec_users_created.employee_key  
                                    LEFT OUTER JOIN dbo.xrf_curr_names AS xrf_curr_names_settl ON dbo.acct_doc.settl_curr_cd = xrf_curr_names_settl.curr_cd  
                                    LEFT OUTER JOIN dbo.xrf_curr_names AS xrf_curr_names_orig ON dbo.acct_doc.curr_cd = xrf_curr_names_orig.curr_cd  
                                    LEFT OUTER JOIN dbo.xrf_doc_type AS xrf_doc_type ON dbo.acct_doc.doc_type_cd = xrf_doc_type.doc_type_cd  
                                    LEFT OUTER JOIN dbo.trty_master ON trty_master.trty_key = acct_doc.trty_key  
                                    LEFT JOIN dbo.account_document_types adt ON dbo.acct_doc.doc_type_cd = adt.doc_type_cd  
                          --WHERE     dbo.acct_doc.doc_type_cd != 'p'  
                            
                        ) t  
