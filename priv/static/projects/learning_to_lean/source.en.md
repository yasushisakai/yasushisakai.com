There is a limit to what we can do alone. Might the ability to ask for help and rely on others be an important part of what makes a person intelligent?

To explore this question, we trained multiple AI models to rely on one another through the concept of delegation. This work shows the process of building and testing this system, comparing its performance with that of individual models working alone.

The work is divided into four chapters. In “Baseline,” three publicly available language models (LLMs) each solve problems independently, and their accuracy is measured to establish a basis for comparison. In “Training 1,” a separate, smaller language model is trained to predict the probability of answering each question correctly. We call this smaller model a “delegator.” In “Training 2,” the delegators learn to build a network that determines whom to delegate to and how much to delegate, taking both accuracy and computational cost into account. Finally, “Validation” uses new questions to examine how the learned system of relying on one another affects accuracy and cost.

## Baseline

![Baseline: overview](assets/baseline.png)

![fig.1 — Detail around the 1.7B and 8B comparison points](assets/details/fig-01-baseline-pareto-focus.png)

At the upper left ([fig.1](assets/details/fig-01-baseline-pareto.png)) is a Pareto curve showing the trade-off between accuracy and cost. The vertical axis shows accuracy, and the horizontal axis shows cost. The number of parameters in each model serves as a proxy for cost. As the video progresses, the solid white line shows the average accuracy across all questions displayed up to that point. The dashed line shows the average for the ten questions currently on screen.
The points on this line are marked by a triangle, a diamond, and an octagon. The triangle at the far left represents Qwen 3's 1.7B model, the diamond in the middle represents the 8B model, and the octagon at the end represents the 32B model. “B” stands for billion: the parameter count indicates the size of the model. These three shapes are used as symbols throughout the work.
The graph shows that the 1.7B model has the lowest accuracy, followed by 8B, then 32B. All three are Qwen 3 LLMs.

![fig.2 — Example MMLU-Pro question and choices](assets/details/fig-02-baseline-questions.png)

To the right of the graph ([fig.2](assets/details/fig-02-baseline-questions.png)) are ten questions with their answer choices. They are drawn from MMLU-Pro, a set of 12,032 questions covering a wide range of fields, including engineering, mathematics, and philosophy. This roughly forty-second section shows the results for all of them.

![fig.3 — Example answers from Qwen 3 1.7B](assets/details/fig-03-baseline-answers.png)

The lower half of the screen ([fig.3](assets/details/fig-03-baseline-answers.png)) shows the results for those ten questions. From left to right are the triangle for 1.7B, the diamond for 8B, and the octagon for 32B. For each question, many symbols indicate the chosen answers and whether they were correct. This is because each model was asked to solve the same question 128 times. The accuracy obtained by repeatedly answering the same question is also used in the training that follows. LLMs generate responses sequentially and probabilistically, so they do not necessarily give the same answer to the same question every time. The arrangement of symbols makes this visible.

One point often comes up here: in everyday use of ChatGPT and similar tools, many exchanges do not have a single correct answer. In AI and LLM research, however, comparing how many questions with verifiable answers a model can solve makes it easier to compare performance. This research and its visualization follow that convention.

## Training 1 “Abstention”

![Training 1 “Abstention”: overview](assets/training_1.png)

Next comes Training 1. As the number suggests, training in this study is divided into two stages. The goal of the first stage is to learn the information needed to judge when it would be better to abstain rather than answer on one's own.

The labels 1.7B, 8B, and 32B appear here again, but it is not the Qwen 3 models themselves that are being trained. Instead, a much smaller model called ModernBERT is used for each of them. ModernBERT also uses the Transformer architecture underlying LLMs, but it is an encoder model suited to building classifiers.

![fig.4 — Later training loss and the three model endpoints](assets/details/fig-04-training_1-loss-focus.png)

The graph at the upper left ([fig.4](assets/details/fig-04-training_1-loss.png)) shows the loss, a measure used during training. Here, it measures how far the predicted probability of a correct answer deviates from the actual accuracy. Three lines correspond to the triangle, diamond, and octagon. Although they fluctuate, the loss can be seen decreasing. In general, a lower value means the predictions are closer to the training target.

The video shows the first pass through the 9,625 training questions. Not all 12,032 questions are used, because some must be held out of training to evaluate the results later.

![fig.5 — Layer 14 parameter legend](assets/details/fig-05-training_1-legend.png)

To the right of the loss graph ([fig.5](assets/details/fig-05-training_1-legend.png)) is a parameter legend. It identifies which parts of the models are represented by the three large bands below. Layers 14 through 21 are listed, each with attention and MLP components. In this study, these eight later layers are trained using a method called LoRA. The large section after layer 21 is the “prediction head,” which uses the preceding computations to output the final probability of a correct answer.

![fig.6 — Detail of weights and accuracy predictions](assets/details/fig-06-training_1-weights.png)

At first glance, the three bands below ([fig.6](assets/details/fig-06-training_1-weights.png)) may look like random patterns. In fact, they are divided into sections corresponding to attention, MLPs, and the final prediction head. Each small 2 × 2-pixel cell represents one weight, with its value shown in shades of gray. Weights that changed particularly strongly during training appear in red or blue: red indicates an increase, and blue a decrease.

Below each band are the model's predictions for individual questions at that point in training. Again, these predictions come from the smaller ModernBERT models, not from Qwen 3. Each predicts how likely the corresponding Qwen 3 model would be to answer a given question correctly. That prediction is compared with the actual accuracy across 128 attempts, and the difference is used to train the predictor.

## Training 2 “Delegation”

![Training 2 “Delegation”: overview](assets/training_2.png)

Next comes Training 2. If Training 1 learned the information needed to judge when to abstain, delegation requires someone else to turn to. This stage therefore learns, from the perspective of each of the three models, how much to entrust to the other two.

![fig.7 — Early utility trend (approximately generations 1–30)](assets/details/fig-07-training_2-utility-focus.png)

The upper-left graph ([fig.7](assets/details/fig-07-training_2-utility.png)) shows “utility.” The evaluation is not simply about high accuracy. It seeks an efficient balance between accuracy and cost. Here, the search runs for 100 generations using a method somewhat similar to a genetic algorithm.

![fig.8 — Detail of the search process](assets/details/fig-08-training_2-search.png)

The graph below ([fig.8](assets/details/fig-08-training_2-search.png)) shows the search process. In each generation, multiple candidates are sampled, and the better-performing ones are used to determine the center of the next search. The spread of sampling around that center is also updated from one generation to the next. Although the diagram has two axes, the search actually involves 780 parameters—a 780-dimensional space. The diagram projects this into two dimensions. In the small overview, the final search trajectory is roughly U-shaped.

![fig.9 — Example candidate router (router 01)](assets/details/fig-09-training_2-routers.png)

On the right ([fig.9](assets/details/fig-09-training_2-routers.png)) are the 32 samples, or candidate routers, for that generation. A router is the mechanism that decides which model should answer a question. Each candidate is evaluated on 9,625 questions. Red frames mark the top sixteen candidates by utility. The strongest among these receive greater weight as the search proceeds to the next generation.

The circular diagram for each candidate router shows, on average, who relies on whom. The whole diagram rotates as though gravity were pulling the side receiving more delegation downward. In this scene, delegation to the diamond—the 8B model—is prominent. The small square beside it shows the values of the 780 parameters being learned at this stage. The outlined bars show each model's average influence through delegation. The solid white bars show how often each model was ultimately selected.

## Validation

![Validation: overview](assets/validation.png)

So far, the first stage has learned the information needed to judge when to abstain, and the second has learned how to delegate. How well does the resulting system perform? The final section, Validation, checks its answers on questions that were not used during training.

![fig.10 — Accuracy–cost comparison in the low-cost region](assets/details/fig-10-validation-pareto-focus.png)

The upper-left graph ([fig.10](assets/details/fig-10-validation-pareto.png)) compares using individual models with using the delegation network. The horizontal axis shows cost, and the vertical axis shows accuracy. The hatched area marks the range in which, under the same cost ceiling, the network achieves higher accuracy than consistently using one fixed model on its own. It shows an improvement in cost-effectiveness.

In this final evaluation, each frame generally shows two questions. Their text and answer choices appear beside the graph. At the upper right, the results obtained by each model working alone are shown again.

![fig.11a — Delegation matrix](assets/details/fig-11a-validation-matrix.png)

![fig.11b — Delegation and selection](assets/details/fig-11b-validation-selection.png)

![fig.11c — Correctness and influence](assets/details/fig-11c-validation-influence.png)

[fig.11 — Open full view](assets/details/fig-11-validation-delegation.png)

Below these ([fig.11](assets/details/fig-11-validation-delegation.png)) are eighteen columns in this view. They show how delegation and selection change for the same question as the setting controlling the emphasis on cost varies. At the top of each column is a delegation matrix. The circular diagram below shows which model delegates to which other model—or where it passes its vote. It then shows how those votes accumulate, which model's answer is adopted, and whether that answer is correct, marked as `hit` or `miss`. At the bottom of each column is influence: how much a model was relied upon relative to the others. An influence of “1” means there was no additional contribution from delegation by other models. This is the minimum possible value and the baseline, indicated by a dotted line.

## Conclusion

Across these four stages, the study trains a delegation network among three models and tests whether it can achieve better performance or greater efficiency than using the models individually.

Although the work is technical, the experiment is motivated by the hypothesis that delegation is one of the fundamental elements of intelligence. In everyday life, perhaps intelligent people are not those who do everything themselves, but those who can entrust tasks to others at the right moment and turn to someone when needed. This work presents the relationships among three models as a way to explore whether intelligence can also be understood collectively.
