#------------------------------------------------------
####
#Run 3; Comp year scens
compyear_scens <- read.csv("models/compyear_scens.csv")

#Turn on overdispersion parameter to 2; 2x input SD
compyear_scens$ce.par_phase

#Run with values of 1 and 2

# compyear_scens$sl.cpar.1 <- 1
# compyear_scens$sl.cpar.2 <- 1
# compyear_scens$sa.cpar.1 <- 1
# compyear_scens$sa.cpar.2 <- 1


compyear_scens$sl.cpar.1 <- 3
compyear_scens$sl.cpar.2 <- 3
compyear_scens$sa.cpar.1 <- 3
compyear_scens$sa.cpar.2 <- 3

#Make new data labels with an additional digit
compyear_scens$scenarios
compyear_scens$scenarios <- gsub("D41","D411",  compyear_scens$scenarios)
compyear_scens$scenarios <- gsub("D42","D422",  compyear_scens$scenarios)
compyear_scens$scenarios <- gsub("D43","D433",  compyear_scens$scenarios)
compyear_scens$scenarios <- gsub("D44","D444",  compyear_scens$scenarios)
compyear_scens$scenarios <- gsub("D45","D455",  compyear_scens$scenarios)
compyear_scens$scenarios <- gsub("D46","D466",  compyear_scens$scenarios)

compyear_scens$scenarios <- paste0(compyear_scens$scenarios, "_cpar3_both")

#------------------------------------------------------
# Test Run
# scname <- run_ss3sim(iterations = 60, simdf = compyear_scens[1, ])


om <- SS_output("results/D411_OM14_EM11_cpar1_both/60/om")
em <- SS_output("results/D411_OM14_EM11_cpar1_both/60/em")

om1 <- SS_output("results/D411_OM14_EM11_cpar1/1/om")
em1 <- SS_output("results/D411_OM14_EM11_cpar1/1/em")

om3 <- SS_output("results/D411_OM14_EM11_cpar1_both_cpar3_both/60/om")
em3 <- SS_output("results/D411_OM14_EM11_cpar1_both_cpar3_both/60/em")

# SS_plots(em)
omem_res <- list()
omem_res[[1]] <- om
omem_res[[2]] <- em
omem_res[[3]] <- om1
omem_res[[4]] <- em1
omem_res[[5]] <- om3
omem_res[[6]] <- em3


names(omem_res) <- c("results/D411_OM14_EM11_cpar1_both/60/om",
                     "results/D411_OM14_EM11_cpar1_both/60/em",
                     "results/D411_OM14_EM11_cpar1/1/om",
                     "results/D411_OM14_EM11_cpar1/1/em",
                     "results/D411_OM14_EM11_cpar3_both/60/om",
                     "results/D411_OM14_EM11_cpar3_both/60/em")


#Check the Dirichlet sampling
agecomps <- lapply(omem_res, FUN = function(xx) xx$agedbase)
names(agecomps) <- names(omem_res)
agecomps <- ldply(agecomps)

agecomps$model <- ldply(strsplit(agecomps[, 1], split = "/") ) %>% pull(V2)
agecomps$omem <- ldply(strsplit(agecomps[, 1], split = "/") ) %>% pull(V4)

omage <- agecomps %>% filter(omem == "om")
emage <- agecomps %>% filter(omem == "em")

omage$omvalue <- omage$Exp
emage$emvalue <- emage$Obs
emage$emfit <- emage$Exp

a1 <- omage %>% select(Yr, Fleet, Kind, Bin,model, omvalue)
a2 <- emage %>% select(Yr, Fleet, Kind, Bin, model, emvalue, emfit)

a1 %>% distinct(Bin, model) %>% filter(model == "D411_OM14_EM11_cpar3_both")
a2 %>% distinct(Bin, model) %>% filter(model == "D411_OM14_EM11_cpar3_both")



agecomp_re <- a1 %>% left_join(a2) %>% 
  mutate(dat_error = emvalue - omvalue,
         dat_re = (emvalue - omvalue) / omvalue, 
         est_error = emfit - emvalue,
         est_re = (emfit - emvalue) / emvalue)




agecomp_re %>% ggplot(aes(x = factor(Bin), y = dat_error)) + geom_violin() +
  facet_grid(Fleet ~ model) + geom_hline(aes(yintercept = 0), lty = 2)





agecomp_re %>% ggplot(aes(x = Bin, y = dat_error, 
                          group = Yr)) + geom_line() + 
  facet_grid(Fleet ~ model)



agecomp_re %>% filter(Yr == 12) %>% ggplot(aes(x = Bin)) + 
  geom_line(aes(y = omvalue)) + geom_line(aes(y = emvalue), col = 'red') + 
  geom_line(aes(y = emfit), col = 'red', lty = 2) + 
  facet_wrap(~ Fleet)


agecomp_re %>% distinct(model, Fleet) %>% filter(model == "D444_OM14_EM11_cpar1")




#------------------------------------------------------
#Run models
iters <- 1:50
ncores <- 50
cl <- makeCluster(ncores)
registerDoParallel(cl)
start_time <- Sys.time()
scname <- run_ss3sim(iterations = iters, simdf = compyear_scens, parallel = T,
                     parallel_iterations = T)

stopCluster(cl)
end_time <- Sys.time() - start_time
print(end_time) #2 hour run




#------------------------------------------------------
#Read in Results
iters <- 1:50
# c("411", "422", "433", "444", "455", "466")
#Data scenarios that focus on index sampling
folds <- list.files("results")[grep(paste0("D", c("411", "422", "433", "444", "455", "466"), collapse ="|"), list.files("results"))]
folds <- paste0("results/", folds)

folds <- folds[grep("cpar1", folds)]


# folds <- folds[grep("EM11|EM12|EM13|EM14", folds)]

mods <- c("om", "em")
flz <- expand_grid(folds, iters, mods) %>% mutate(unq = paste(folds,
                                                              iters, mods, sep = '/')) %>%
  pull(unq)


ncores <- 50

cl <- makeCluster(ncores)
registerDoParallel(cl)

start_time <- Sys.time()
reslist <- foreach::foreach(ii = flz, .packages = "r4ss") %dopar%
  SS_output(ii, printstats = F, covar = F)
stopCluster(cl)
end_time <- Sys.time() - start_time; end_time

#50 iterations, 24 scenarios run took 3.2 minutes

names(reslist) <- flz
save(reslist, file = "results/D411toD466_EM11toEM14_cpar1_reslist.Rdata")



#------------------------------------------------------
#Process the results
tsres <- pull_timeseries(reslist)
save(tsres, file = "results/D411toD466_EM11toEM14_cpar1_tsres.Rdata")


tsRE <- calc_re(tsres, colname = "Bio_smry")

# datdesc <- data.frame(datscen = paste0("D", c("411", "422", "433", "444", "455", "466")), 
#                       datdesc  =paste0("D", c("411", "422", "433", "444", "455", "466"), "_F1_", 
#                                        datscen$sl.Nsamp.1, "_F2_", datscen$sl.Nsamp.2))
# datdesc <- datdesc %>% distinct(datscen, datdesc)
# tsRE <- tsRE %>% left_join(datdesc, by = 'datscen')  

#Save the results
save(tsRE, file = "results/D411toD466_EM11toEM14_cpar1_tsRE.Rdata")





#------------------------------------------------------
#Pull OMs and EMs from each folder

models <- list.files("results")
models <- models[-grep(".Rdata", models)]

omem_files <- lapply(1:length(models), FUN = function(ii){
  iter <- list.files(paste0("results/",models[ii]))[1]
  
  omem <- paste0("results/", models[ii],"/", iter)
  omem <- paste0(omem, c("/om", "/em"))
  return(omem)  
})


omem_files <- unlist(omem_files)


ncores <- 100

cl <- makeCluster(ncores)
registerDoParallel(cl)

start_time <- Sys.time()
omem_res <- foreach::foreach(ii = omem_files, .packages = "r4ss") %dopar%
  SS_output(ii, printstats = F)
stopCluster(cl)
end_time <- Sys.time() - start_time; end_time

names(omem_res) <- omem_files
save(omem_res, file = "results/omem_res.Rdata" )


















